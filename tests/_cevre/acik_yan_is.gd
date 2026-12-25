extends Node3D
## Haritadaki yan işler (scripts/acikdunya/yan_is.gd) denemesi. Her tür için: uzakta kurulmaz → yaklaşınca ortam kurulur →
## E istemi → gerçek E ile oyun → ödül, rekor, yıldız → E'ye basılan yere dönüş → uzaklaşınca silinir.
## İki kullanım (ikisi de aynı sınamalar):
##   1) düz zeminde, görüntüsüz:   bash C:/oyun/arac/bassiz.sh res://tests/_cevre/acik_yan_is.tscn tur=okculuk,kazan [kayit=D:/…/k.txt]
##   2) Bölüm 9'un ordugâhında, oyuncunun gözünden kareleriyle (C:/oyun/kare/ajan/yan_is/<tür>_<an>.jpg):
##      ET=yan_is SURE=700 bash C:/oyun/arac/kapak.sh 9 --bekle=10 --adet=0 --kodbekle=690 --kod='var t = load("res://tests/_cevre/acik_yan_is.gd").new()|t.kapak = true|ch.get_tree().root.add_child(t)|t.kos(ch, "kilic,okculuk")'
## kilic, tufek, top'u oyunun kendi test botu oynar; okçulukta gerçek ok atılır; pazarlık teklif teklif oynanır; kazan ve mangala
## açılıp kapatılır (kuralları bu blokta değişmedi). Satırlar "YANIS ok|HATA …", sonda YANIS PASS/FAIL.

const YanIs := preload("res://scripts/acikdunya/yan_is.gd")
const DIZIN := "C:/oyun/kare/ajan/yan_is/"

var kapak := false
var ev: Node3D
var player: Player
var hud: Hud
var iyi := true
var son := []
var merkez := Vector3.ZERO
var bas_yer := Vector3.ZERO           # bölümde: aramanın merkezi (oyuncunun serbest kaldığı yer)
var uzak := Vector3(0, 0.05, 150)
var _f: FileAccess


func _ready() -> void:
	if kapak:
		return
	var turler := "okculuk,kazan,pazarlik,mangala"
	for a: String in OS.get_cmdline_user_args():
		if a.trim_prefix("--").begins_with("tur="):
			turler = a.get_slice("=", 1)
		if a.trim_prefix("--").begins_with("kayit="):
			_f = FileAccess.open(a.get_slice("=", 1), FileAccess.WRITE)
	_yaz("YANIS acildi")
	ev = self
	Props.solid(self, Vector3(500, 1, 500), Vector3(0, -0.5, 0), Color("6a7a4a"))
	player = Player.new()
	add_child(player)
	player.global_position = uzak
	hud = Hud.new()
	add_child(hud)
	get_tree().set_deferred("current_scene", self)
	await _bekle(0.5)
	await _hepsi(turler)


## Bölümün içinde (kapak.sh --kod)
func kos(ch: Node, turler: String) -> void:
	DirAccess.make_dir_recursive_absolute(DIZIN)
	_f = FileAccess.open(DIZIN + "deneme.txt", FileAccess.WRITE)
	ev = ch as Node3D
	player = ch.get("player")
	hud = ch.get("hud")
	_yaz("YANIS acildi")
	var t0 := Time.get_ticks_msec()
	while ch.get("phase") != "free" and Time.get_ticks_msec() - t0 < 200000:      # açılış konuşmasını geç
		if hud.is_choosing():
			hud._choice_made.emit(1)
		for b: bool in [true, false]:
			var e := InputEventAction.new()
			e.action = "advance"
			e.pressed = b
			Input.parse_input_event(e)
			await get_tree().process_frame
		await get_tree().create_timer(0.2).timeout
	_yaz("YANIS serbest gezi: %s, %.0f sn sürdü" % [ch.get("phase"), (Time.get_ticks_msec() - t0) / 1000.0])
	bas_yer = player.global_position
	merkez = bas_yer
	uzak = merkez + Vector3(100, 0, 60)
	var h := ev.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(uzak + Vector3(0, 40, 0), uzak - Vector3(0, 40, 0), 1))
	uzak = (h["position"] if not h.is_empty() else uzak) + Vector3(0, 0.1, 0)
	hud.set_objective("HEDEF_DENEME", uzak, 2.0)
	await _hepsi(turler)


func _hepsi(turler: String) -> void:
	seed(1453)
	_bak("bos_yer", YanIs.bos_yer(ev, merkez + Vector3(40, 0, 0), 4.0) != Vector3.INF)
	_bak("bilinmeyen tur kurulmaz", YanIs.kur(ev, "gures", Transform3D.IDENTITY) == null)
	for t in turler.split(","):
		await _dene(t)
	if kapak:
		_bak("bolumun hedefi geri geldi", hud._hedef_ham == "HEDEF_DENEME" and hud.marker.target != null, hud._hedef_ham)
	_yaz("YANIS %s kese=%d" % ["PASS" if iyi else "FAIL", YanIs.kese()])
	get_tree().quit(0 if iyi else 1)


func _yaz(m: String) -> void:
	m += "  [%.0f sn]" % (Time.get_ticks_msec() / 1000.0)
	print(m)
	if _f:
		_f.store_line(m)
		_f.flush()


func _bak(ad: String, kosul: bool, ek: Variant = "") -> void:
	_yaz("YANIS %s %s %s" % ["ok" if kosul else "HATA", ad, ek])
	iyi = iyi and kosul


## Dolu makinede tek kare saniyeler sürebilir: süreyle birlikte birkaç kare ve fizik adımı da geçsin
func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn, false).timeout
	for i in 6:
		await get_tree().physics_frame
		await get_tree().process_frame


func _bekle_ki(k: Callable, sn: float) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < sn * 1000.0:
		if k.call():
			return true
		await get_tree().process_frame
	return false


func _cek(ad: String) -> void:
	if not kapak:
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(DIZIN + ad + ".jpg", 0.9)
	_yaz("KARE " + ad)


## Oyuncuyu noktanın yerelindeki p'ye koyar, bak'a çevirir
func _koy(yi: Node3D, p: Vector3, bak: Vector3) -> void:
	player.global_position = yi.to_global(YanIs.Ortam.yer(yi, p.x, p.z)) + Vector3(0, 0.05, 0)
	player.velocity = Vector3.ZERO
	player.face(yi.to_global(bak))


func _dene(t: String) -> void:
	son = []
	for k: String in ["yi_dene_" + t, "yi_yildiz_dene_" + t]:      # deneme profilinde önceki koşunun rekoru kalır
		GameState.stats.erase(k)
	player.frozen = false
	var boy: float = {"okculuk": 11.0, "tufek": 34.0, "top": 58.0}.get(t, 0.0)
	var yon := 0.6
	if kapak:      # her türe bölümün içinde gerçek boş yer
		var yr: Variant = null
		for r: float in [8.0, 6.5, 5.0]:
			if yr == null:
				yr = YanIs.yer_ara(ev, bas_yer, r, boy, 240.0 if t == "top" else 130.0)
		_bak(t + " yer_ara", yr != null, yr.origin if yr != null else "yok")
		if yr == null:
			return
		merkez = yr.origin
		yon = yr.basis.get_euler().y
		uzak = merkez + (Vector3(-110, 0, 0) if merkez.x > 0.0 else Vector3(110, 0, 0))
		var h := ev.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(uzak + Vector3(0, 40, 0), uzak - Vector3(0, 40, 0), 1))
		uzak = (h["position"] if not h.is_empty() else uzak) + Vector3(0, 0.1, 0)
	elif boy > 0.0:
		yon = YanIs.yon_bul(ev, merkez, boy)
		_bak(t + " yon", not is_nan(yon), yon)
	player.global_position = uzak
	player.velocity = Vector3.ZERO
	await _bekle(0.7)
	if t == "mangala":      # hazır nokta: dünyada zaten duran E alanına bağlanır
		var m := Node3D.new()
		m.name = "SarayMasasi"
		ev.add_child(m)
		m.global_position = merkez
		Props.interactable(m, "mg:mangala", Vector3(1.4, 1.2, 1.4), Vector3(0, 0.8, 0))
	var ikiz := Props.interactable(ev, "mg:archery", Vector3.ONE, merkez + Vector3(30, 1, 30)) if t == "okculuk" else null
	var yi: Node3D = YanIs.kur(ev, t, Transform3D(Basis(Vector3.UP, yon), merkez), {"ad": "dene_" + t})
	yi.bitti.connect(func(a: String, p: int, k: bool, o: int) -> void: son = [a, p, k, o])
	await _bekle(0.5)
	_bak(t + " uzakta kurulmaz", yi._ortam == null and yi._govde == null)
	_bak(t + " ustune ikinci nokta gelmez", YanIs.bos_yer(ev, merkez, 4.0).distance_to(yi.global_position) > 12.0)
	var g: Vector3 = yi._t.get("govde", Vector3.UP)
	_koy(yi, Vector3(2.4, 0, 9.5), Vector3(0, 1.1, -1.0))
	var kare := Engine.get_process_frames()
	_bak(t + " kuruldu", await _bekle_ki(func() -> bool: return is_instance_valid(yi._govde), 100.0),
		"seyirci=%d dugum=%d kare=%d" % [yi.seyirci.size(), yi._ortam.find_children("*", "Node3D", true, false).size() if yi._ortam else 0, Engine.get_process_frames() - kare])
	if kapak and t != "mangala":
		await _bekle(2.0)
		await _cek(t + "_1genel")
		_koy(yi, Vector3(7.4, 0, -1.2) if t in ["tufek", "top"] else Vector3(6.6, 0, -5.4), Vector3(0, 1.0, 1.2))
		await _bekle(0.8)
		await _cek(t + "_2yan")
	_koy(yi, Vector3(g.x, 0, g.z + 1.9), g)
	await _bekle(0.5)
	yi._yokla()
	var t0 := Time.get_ticks_usec()
	for i in 1000:
		yi._yokla()
	_yaz("YANIS olcu %s duran oyuncuda yoklama %.4f ms (0,3 sn'de bir)" % [t, (Time.get_ticks_usec() - t0) / 1000000.0])
	await _bekle_ki(func() -> bool: return player.focus_id == yi._kimlik and hud.prompt_text() != "", 6.0)
	_bak(t + " istem", player.focus_id == yi._kimlik and hud.prompt_text() != "", hud.prompt_text() if player.focus_id == yi._kimlik else "odak='%s' yer=%s" % [player.focus_id, yi.to_local(player.global_position)])
	await _cek(t + "_3istem")
	var bas := player.global_position
	var kese: int = YanIs.kese()
	GameState.autotest = t in ["kilic", "tufek", "top"]
	var e := InputEventAction.new()
	e.action = "interact"
	e.pressed = true
	player._unhandled_input(e)
	await get_tree().process_frame
	_bak(t + " basladi", YanIs.oynaniyor(get_tree()), "yer_acildi=%s" % yi.yer_acan.all(func(n) -> bool: return not n.visible))
	var sure := Time.get_ticks_msec()
	if kapak:
		_oyun_kareleri(t)
	match t:
		"okculuk": await _okcu(ikiz, yi)
		"kazan", "mangala":
			await _bekle(5.0 if kapak else 1.0)
			var mg := _mg()
			if t == "kazan":
				_bak("kazan yeri", mg.merkez.distance_to(yi.global_position) < 0.1, mg.merkez)
			mg._sahne_topla()
			mg.finish(90 if t == "kazan" else 27, true)
		"pazarlik": await _pazar()
	_bak(t + " bitti", await _bekle_ki(func() -> bool: return not son.is_empty(), 130.0), "[tur, puan, kazandi, akce]=%s  %.1f sn" % [son, (Time.get_ticks_msec() - sure) / 1000.0])
	GameState.autotest = false
	await _bekle(0.5)
	await _cek(t + "_6bitis")
	if kapak and t in ["kilic", "tufek", "top"]:      # el ve eşya geri geldi mi
		await _bekle(1.5)
		await _cek(t + "_7sonra")
	if not son.is_empty():
		_bak(t + " odul", (YanIs.kese() - kese == son[3]) and (son[3] > 0) == son[2], "kese=%d yildiz=%d rekor=%d" % [YanIs.kese(), yi.yildiz(), yi.rekor()])
		_bak(t + " rekor", yi.rekor() == (son[1] if son[2] else 0) and (yi.yildiz() > 0) == son[2])
	_bak(t + " dondu", t == "top" or player.global_position.distance_to(bas) < 0.8, "%.2f m" % player.global_position.distance_to(bas))
	_bak(t + " serbest", not player.frozen and not player.combat and player.speed_mult == 1.0 and not YanIs.oynaniyor(get_tree()))
	_bak(t + " dekor geri", yi.yer_acan.all(func(n) -> bool: return n.visible))
	if t in ["kilic", "tufek", "top"]:      # yürüyüp gidene ödül yok, el ve hedef geri gelir
		_koy(yi, Vector3(g.x, 0, g.z + 1.9), g)
		await _bekle(0.4)
		son = []
		kese = YanIs.kese()
		var b2: bool = yi.oyna()
		await _bekle(2.0)
		player.global_position = yi.to_global(Vector3(0, 0, 40)) + Vector3(0, 1.0, 0)
		var birakti := await _bekle_ki(func() -> bool: return not YanIs.oynaniyor(get_tree()), 12.0)
		await _bekle(0.3)
		_bak(t + " yarida birakma", b2 and birakti and son.is_empty() and YanIs.kese() == kese and not player.frozen and not player.combat and player.speed_mult == 1.0,
			"basladi=%s birakti=%s son=%s donuk=%s savas=%s" % [b2, birakti, son, player.frozen, player.combat])
	if ikiz:
		_bak("ikiz kimlik geri", ikiz.get_meta("interact_id") == "mg:archery")
		ikiz.queue_free()
	var b: Array = YanIs.noktalar(get_tree())
	_bak(t + " harita", b.size() == 1 and b[0]["tur"] == t and b[0]["isim"] != "", b[0]["isim"])
	player.global_position = uzak
	await _bekle(0.8)
	_bak(t + " silindi", yi._ortam == null and yi.seyirci.is_empty())
	yi.queue_free()
	if ev.has_node("SarayMasasi"):
		ev.get_node("SarayMasasi").queue_free()
	await _bekle(0.2)


func _oyun_kareleri(t: String) -> void:
	await _bekle(3.0)
	await _cek(t + "_4oyun")
	await _bekle(8.0 if t == "top" else 3.0)
	await _cek(t + "_5oyun")


func _mg() -> Node:
	for c in hud.get_children():
		if c is MiniGame and not c.is_queued_for_deletion():
			return c
	return null


## Gerçek atış: gerer, nişanı ortaya yakın tutar, bırakır
func _okcu(ikiz: Node, yi: Node3D) -> void:
	await _bekle(0.5)
	var mg := _mg() as MiniGameArchery
	_bak("okculuk ikiz sustu", ikiz.get_meta("interact_id") == "")
	_bak("okculuk alani", mg._kok != null and mg._kok.global_position.distance_to(yi.global_position) < 0.3, mg._kok.global_position if mg._kok else "")
	var t := Time.get_ticks_msec()
	while not mg._over and Time.get_ticks_msec() - t < 70000:
		mg._aim = Vector2(0.0, 0.05)
		mg.ger()
		await _bekle(1.3)
		mg._aim = Vector2(0.0, 0.05)
		mg.birak()
		await _bekle(1.2)
	_bak("okculuk sekiz ok", mg._over, "puan=%d" % mg._score)
	await _bekle(1.0)
	mg._kapat()


func _pazar() -> void:
	await _bekle(0.8)
	var mg := _mg() as MiniGameHaggle
	for i in 12:
		if mg._over:
			break
		mg._act(1)
		await _bekle(0.6)
	_bak("pazarlik sonuc", mg._over, "anlasma=%s" % mg._deal)
	await _bekle(0.5)
	mg._finish_now()
