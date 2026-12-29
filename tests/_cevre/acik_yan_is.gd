extends Node3D
## Haritadaki yan işler (scripts/acikdunya/yan_is.gd) denemesi. Her tür için: uzakta kurulmaz → yaklaşınca ortam kurulur →
## E istemi → gerçek E ile oyun → ödül, rekor, yıldız → E'ye basılan yere dönüş → uzaklaşınca silinir.
## İki kullanım:
##   1) düz zeminde, görüntüsüz:   SURE=240 N=200 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/acik_yan_is.tscn tur=mantik [kayit=D:/…/k.txt]
##      tur=mantik: iptal, kapalı nokta, ip halka, geri sarılan ödül, ikiz nokta, tek dekor, yan görev, yer arama, kol; ya da tur=okculuk,kazan …
##      Tek parça: tur=mantik:kol (süre 240 sn'yi aşarsa böl)
##   2) Bölüm 9'un ordugâhında, oyuncunun gözünden kareleriyle (C:/oyun/kare/ajan/yan_is/<tür>_<an>.jpg):
##      ET=yan_is SURE=700 bash C:/oyun/arac/kapak.sh 9 --bekle=10 --adet=0 --kodbekle=690 --kod='var t = load("res://tests/_cevre/acik_yan_is.gd").new()|t.kapak = true|ch.get_tree().root.add_child(t)|t.kos(ch, "kilic,okculuk")'
##      "hazir": seviyede duranlar (Kadri'nin kazanı, Hasan'ın okçuluğu, Urban'ın tezgâhı) kendi yerinde, sonra mangala penceresi; "kilic:B" gibi Bizans tarafı,
##      "pazarlik:wine" gibi öbür satıcılar yalnız kurulup çekilir
## kilic, tufek, top'u oyunun kendi test botu oynar; okçulukta gerçek ok atılır; pazarlık teklif teklif oynanır; kazan ve mangala
## açılıp kapatılır (kuralları bu blokta değişmedi). Satırlar "YANIS ok|HATA …", sonda YANIS PASS/FAIL.

const YanIs := preload("res://scripts/acikdunya/yan_is.gd")
const MEYDAN := [Rect2(-26, -36, 52, 62), Rect2(-9, -92, 18, 60), Rect2(-22, -84, 44, 30)]      # CampDay._build_scenery'nin boş bıraktığı yerler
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
	_bak("bilinmeyen tur kurulmaz", YanIs.kur(ev, "gures", Transform3D.IDENTITY) == null)
	for t in turler.split(","):
		if t.begins_with("mantik"):      # "mantik" ya da tek parçası: "mantik:kilic"
			await _mantik(t.get_slice(":", 1) if t.contains(":") else "")
		elif t == "hazir":
			await _hazir()
		elif t.contains(":"):
			await _gorun(t.get_slice(":", 0), t.get_slice(":", 1))
		else:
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
	GameState.flags.erase("yi_odenen_dene_" + t)
	player.frozen = false
	var yer := await _yer(t)
	if yer == Transform3D():
		return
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
	var yi: Node3D = YanIs.kur(ev, t, yer, {"ad": "dene_" + t})
	yi.bitti.connect(func(a: String, p: int, k: bool, o: int) -> void: son = [a, p, k, o])
	await _bekle(0.5)
	_bak(t + " uzakta kurulmaz", yi._ortam == null and yi._govde == null)
	var g: Vector3 = yi._t.get("govde", Vector3.UP)
	_koy(yi, Vector3(2.4, 0, 9.5), Vector3(0, 1.1, -1.0))
	var kare := Engine.get_process_frames()
	var once_ := await _kare_olc(func(n: int) -> bool: return n >= 20 or yi._ortam != null)
	var kur_ := await _kare_olc(func(_n: int) -> bool: return is_instance_valid(yi._govde))
	var sonra_ := await _kare_olc(func(n: int) -> bool: return n >= 40)
	_yaz("YANIS olcu %s kare ms [orta, en uzun]: kurulmadan %s, kurulurken %s, kurulu %s" % [t, once_, kur_, sonra_])
	_bak(t + " kuruldu", is_instance_valid(yi._govde),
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
	var hikaye := t in ["kilic", "tufek", "top"] and not kapak      # oyun sürerken bölüm yeni hedef yazar: araya girmez, sonunda o konur
	if hikaye:
		await _bekle(2.5)
		var oyunun: String = hud._hedef_ham
		hud.set_objective("HIKAYE_YENI", player, 1.0)
		await _bekle(0.3)
		_bak(t + " hikaye yazisi oyuna karismaz", hud._hedef_ham != "HIKAYE_YENI" and oyunun != "", "%s -> %s" % [oyunun.left(40), hud._hedef_ham.left(40)])
	var sure := Time.get_ticks_msec()
	if kapak:
		_oyun_kareleri(t)
		_yaz("YANIS olcu %s oyunda kare ms %s" % [t, await _kare_olc(func(n: int) -> bool: return n >= 40)])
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
	if hikaye:
		_bak(t + " hikayenin yeni hedefi kondu", hud._hedef_ham == "HIKAYE_YENI" and hud.marker.target == player, hud._hedef_ham)
	if kapak and t in ["kilic", "tufek", "top"]:      # el ve eşya geri geldi mi
		await _bekle(1.5)
		await _cek(t + "_7sonra")
	if not son.is_empty():
		_bak(t + " odul", (YanIs.kese() - kese == son[3]) and (son[3] > 0) == son[2], "kese=%d yildiz=%d rekor=%d" % [YanIs.kese(), yi.yildiz(), yi.rekor()])
		_bak(t + " rekor", yi.rekor() == (son[1] if son[2] else 0) and (yi.yildiz() > 0) == son[2])
	_bak(t + " dondu", t == "top" or player.global_position.distance_to(bas) < 0.8, "%.2f m" % player.global_position.distance_to(bas))
	_bak(t + " serbest", not player.frozen and not player.combat and player.hiz() == 1.0 and not YanIs.oynaniyor(get_tree()))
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
		_bak(t + " yarida birakma", b2 and birakti and son.is_empty() and YanIs.kese() == kese and not player.frozen and not player.combat and player.hiz() == 1.0,
			"basladi=%s birakti=%s son=%s donuk=%s savas=%s" % [b2, birakti, son, player.frozen, player.combat])
	if ikiz:
		_bak("ikiz kimlik geri", ikiz.get_meta("interact_id") == "mg:archery")
		ikiz.queue_free()
	var b: Array = YanIs.noktalar(get_tree())
	_bak(t + " harita", b.any(func(x: Dictionary) -> bool: return x["dugum"] == yi and x["isim"] != ""), yi.isim())
	player.global_position = uzak
	await _bekle(0.8)
	_bak(t + " silindi", yi._ortam == null and yi.seyirci.is_empty())
	yi.queue_free()
	if ev.has_node("SarayMasasi"):
		ev.get_node("SarayMasasi").queue_free()
	await _bekle(0.2)


## Koşul dolana dek kare süreleri: [orta, en uzun] ms
func _kare_olc(k: Callable) -> Array:
	var l: Array[float] = []
	var t0 := Time.get_ticks_msec()
	var s := Time.get_ticks_usec()
	while not k.call(l.size()) and Time.get_ticks_msec() - t0 < 100000:
		await get_tree().process_frame
		l.append((Time.get_ticks_usec() - s) / 1000.0)
		s = Time.get_ticks_usec()
	l.sort()
	return [] if l.is_empty() else [snappedf(l[l.size() / 2], 0.1), snappedf(l[-1], 0.1)]


## Türe yer: bölümde gerçek arama, düz zeminde olduğu yer
func _yer(t: String) -> Transform3D:
	var yr := Transform3D(Basis(Vector3.UP, 0.6), merkez)
	if not kapak:
		return yr
	var t0 := Time.get_ticks_msec()
	var k0 := Engine.get_process_frames()
	var b: Variant = await YanIs.yer_bul(ev, "kazan" if t == "mangala" else t, bas_yer, 240.0 if t == "top" else 130.0, 2.0, MEYDAN)
	_bak(t + " yer_bul", b != null, "%s  %d ms, %d kare" % [b.origin if b != null else "yok", Time.get_ticks_msec() - t0, Engine.get_process_frames() - k0])
	if b == null:
		return Transform3D()
	merkez = b.origin
	uzak = merkez + (Vector3(-110, 0, 0) if merkez.x > 0.0 else Vector3(110, 0, 0))
	var h := ev.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(uzak + Vector3(0, 40, 0), uzak - Vector3(0, 40, 0), 1))
	uzak = (h["position"] if not h.is_empty() else uzak) + Vector3(0, 0.1, 0)
	return b


## Yalnız kurulup bakılır: Bizans tarafı, öbür satıcılar
func _gorun(t: String, ek: String) -> void:
	var yer := await _yer(t)
	if yer == Transform3D():
		return
	var yi: Node3D = YanIs.kur(ev, t, yer, {"ad": "gorun", "taraf": "B" if ek == "B" else "O", "satici": ek})
	_koy(yi, Vector3(2.0, 0, 8.6), Vector3(0, 1.1, -1.0))
	_bak("%s:%s kuruldu" % [t, ek], await _bekle_ki(func() -> bool: return is_instance_valid(yi._govde), 100.0))
	await _bekle(2.0)
	await _cek("%s_%s" % [t, ek])
	yi.queue_free()
	await _bekle(0.3)


## Seviyede hazır duranlar: tek çağrıyla bağlanır, kendi yerinde açılır
func _hazir() -> void:
	var l: Array = YanIs.bagla(ev, ev)
	var ikinci: Array = YanIs.bagla(ev, ev)
	_bak("bagla", l.size() >= 3 and ikinci.is_empty(), l.map(func(n) -> String: return n.tur + ":" + n.ad))
	for yi in l:
		if yi.tur not in ["kazan", "okculuk", "pazarlik"]:
			continue
		son = []
		yi.bitti.connect(func(a: String, p: int, k: bool, o: int) -> void: son = [a, p, k, o])
		var e: Vector3 = yi.global_position
		var on: Vector3 = {"kazan": Vector3(0, 0, 2.2), "okculuk": Vector3(0, 0, 1.6), "pazarlik": Vector3(0, 0, 1.9)}[yi.tur]
		player.global_position = Vector3(e.x, 0, e.z) + yi.global_basis * on
		player.global_position.y = yi.to_global(YanIs.Ortam.yer(yi, on.x, on.z)).y + 0.05
		player.velocity = Vector3.ZERO
		player.face(e)
		await _bekle(1.2)
		yi._yokla()
		await _bekle_ki(func() -> bool: return player.focus_id == yi._kimlik, 4.0)
		await _cek("hazir_%s_1istem" % yi.tur)
		_bak("hazir %s basladi" % yi.tur, yi.oyna(), "odak=%s hal=%d" % [player.focus_id, yi._hal])
		await _bekle(4.0)
		await _cek("hazir_%s_2oyun" % yi.tur)
		var mg := _mg()
		if mg == null:
			continue
		mg._sahne_topla()
		mg.finish(90, true)
		_bak("hazir %s bitti" % yi.tur, await _bekle_ki(func() -> bool: return not son.is_empty(), 10.0), son)
		await _bekle(1.0)
		await _cek("hazir_%s_3sonra" % yi.tur)
	for yi in l:
		yi.queue_free()
	await _dene("mangala")      # masası sarayda ve Galata'da: burada boş E alanıyla yalnız oyun penceresi görülür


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


# ---------------------------------------------------------------- mantık (görüntüsüz)

func _kur_bekle(t: String, yer: Transform3D, s := {}) -> Node3D:
	var yi: Node3D = YanIs.kur(ev, t, yer, s)
	var g: Vector3 = yi._t.get("govde", Vector3.UP)
	_koy(yi, Vector3(g.x, 0, g.z + 1.9), g)
	await _bekle_ki(func() -> bool: return is_instance_valid(yi._govde), 60.0)
	await _bekle(0.3)
	return yi


func _bas_e(id: String) -> void:
	player.focus_id = id
	var e := InputEventAction.new()
	e.action = "interact"
	e.pressed = true
	player._unhandled_input(e)
	await get_tree().process_frame


func _mantik(yalniz := "") -> void:
	for a in GameState.stats.keys():
		if str(a).begins_with("yi_"):
			GameState.stats.erase(a)
	for m: String in ["yer", "iptal", "kilic", "kapali", "ikiz", "gorev", "kol", "ordugah"]:
		if yalniz in ["", m]:
			await call("_m_" + m)


## Yer arama: atış hattında oturan Soldier, donmuş kalabalık (yumusak çağrılmamış) ve çadır varken hiçbiri hatta kalmaz
func _m_yer() -> void:
	var k := Node3D.new()
	ev.add_child(k)
	var m := Vector3(0, 0, 20)
	player.global_position = m + Vector3(0, 0.05, 0)
	var kisi: Array[Vector3] = []
	for i in 40:
		var a := i * 0.97
		var p := m + Vector3(cos(a), 0, sin(a)) * (9.0 + i * 1.7)
		if i % 2 == 0:
			var s := Soldier.new()
			s.position = p
			k.add_child(s)
		else:
			Crowd.place(k, [[Transform3D(Basis(), p), Crowd.ott(i)]])
		kisi.append(p)
	Props.solid(k, Vector3(6, 3, 6), m + Vector3(14, 1.5, -20), Color.GRAY)
	await _bekle(0.3)
	var g: Dictionary = YanIs.Yer.kisiler(get_tree())
	var top_ := 0
	for v: Array in g.values():
		top_ += v.size()
	_bak("yer: herkes sayildi", top_ >= 40, top_)
	var yerler := {}
	for t: String in ["kilic", "tufek", "top"]:
		var t0 := Time.get_ticks_msec()
		var en_uzun := [0]
		var yr: Variant = await YanIs.yer_bul(ev, t, m, 200.0)
		var iyi_ := yr != null
		var kim := ""
		if yr != null:
			var ters: Transform3D = (yr as Transform3D).affine_inverse()
			var hat: Array = YanIs.hat(t)
			for q in kisi:
				var l := ters * q
				if not hat.is_empty() and absf(l.x) < hat[0] and l.z < -1.0 and l.z > -hat[1]:
					iyi_ = false
					kim = str(l)
				for d: Array in YanIs.ayak(t):
					if Vector2(l.x - d[0], l.z - d[1]).length() < d[2]:
						iyi_ = false
						kim = str(l)
			yerler[t] = yr
			YanIs.kur(ev, t, yr, {"ad": "yer_" + t})
		_bak("yer: " + t, iyi_, "%s %s %d ms" % [yr.origin if yr != null else "yok", kim, Time.get_ticks_msec() - t0])
	_bak("yer: hatlar ayri", yerler.size() == 3 and not YanIs.Yer._carpar(yerler["kilic"], YanIs.Yer.yaricap(YanIs.ayak("kilic")), [], [{"yer": yerler["tufek"], "r": YanIs.Yer.yaricap(YanIs.ayak("tufek")), "hat": YanIs.hat("tufek")}]))
	for n in get_tree().get_nodes_in_group("yan_is"):
		n.queue_free()
	k.queue_free()
	await _bekle(0.3)


## ac(false) oyunun ortasında gelir: aynı karede biter, sonradan hiçbir şeye dokunmaz
func _m_iptal() -> void:
	for t: String in ["kilic", "tufek", "top", "okculuk"]:
		for an: float in [0.05, 1.2]:      # kararırken ve oyunun ortasında
			hud.set_objective("ESKI", player, 1.0)
			var yi := await _kur_bekle(t, Transform3D(Basis(), Vector3(0, 0, 60)), {"ad": "ip_" + t})
			var olay := []
			yi.bitti.connect(func(_a, _b, _c, _d) -> void: olay.append("bitti"))
			yi.birakildi.connect(func(_a) -> void: olay.append("birakildi"))
			var b: bool = yi.oyna()
			await get_tree().create_timer(an).timeout
			var suren: bool = YanIs.oynaniyor(get_tree())
			yi.ac(false)
			var anda: bool = not YanIs.oynaniyor(get_tree()) and not player.combat and not player.frozen and hud._hedef_ham == "ESKI" and hud._fade.color.a < 0.01 and olay == ["birakildi"]
			var ek := "basladi=%s suruyor=%s donuk=%s savas=%s hedef=%s perde=%.2f %s" % [b, suren, player.frozen, player.combat, hud._hedef_ham, hud._fade.color.a, olay]
			player.frozen = true      # bölüm sahnesini kurar
			hud.set_objective("YENI")
			var p := player.global_position
			await _bekle(5.0 if t == "kilic" and an > 1.0 else 1.6)
			_bak("iptal %s %.2f" % [t, an], b and suren and anda and player.frozen and hud._hedef_ham == "YENI" and player.global_position.distance_to(p) < 0.1 and olay.size() == 1 and _mg() == null,
				ek + " → donuk=%s hedef=%s %s" % [player.frozen, hud._hedef_ham, olay])
			player.frozen = false
			yi.queue_free()
			await _bekle(0.3)


## İp halka: içinden geçilmez, ağzından çıkan kaybeder; ödül keseyle birlikte geri sarılır
func _m_kilic() -> void:
	var yi := await _kur_bekle("kilic", Transform3D(Basis(), Vector3(0, 0, 60)), {"ad": "halka"})
	yi.bitti.connect(func(a: String, p: int, k: bool, o: int) -> void: son = [a, p, k, o])
	son = []
	_bak("halka basladi", yi.oyna())
	await _bekle(1.2)
	for d in hud.get_children():
		if d is Duel:
			d.bot_idle = true
	var en := 0.0
	for a: float in [0.0, 0.7, 1.4, 2.6, 3.4, 4.1, 5.2]:      # yedi yana, ipe doğru koşar gibi
		player.global_position = yi.to_global(Vector3(0, 0.05, 0))
		for i in 80:
			player.global_position += Vector3(cos(a), 0, -absf(sin(a)) if absf(cos(a)) < 0.9 else sin(a)) * 0.08
			await get_tree().physics_frame
		var l: Vector3 = yi.to_local(player.global_position)
		en = maxf(en, Vector2(l.x, l.z).length())
	_bak("halka ip tutar", en < 4.7 and yi._hal == YanIs.Hal.OYUN, "en uzak %.2f" % en)
	yi.rakip.position = Vector3(4.4, yi.rakip.position.y, 0)
	await _bekle(1.0)
	_bak("halka rakip iceride", Vector2(yi.rakip.position.x, yi.rakip.position.z).length() < 3.6, yi.rakip.position)
	player.global_position = yi.to_global(Vector3(0, 0.05, 3.9))
	for i in 20:
		player.global_position += Vector3(0, 0, 0.08)
		await get_tree().physics_frame
	var c := player.global_position
	await _bekle_ki(func() -> bool: return not son.is_empty(), 8.0)
	_bak("halkadan cikan kaybeder", son.size() == 4 and not son[2] and son[3] == 0 and player.global_position.distance_to(c) < 0.6 and not player.frozen, son)
	await _bekle_ki(func() -> bool: return not yi._mesgul, 8.0)
	var ilk := []
	for i in 3:      # kazan, kazan, sonra bölüm geri sarılmış gibi bayraklar silinir
		if i == 2:
			GameState.flags.clear()
		var once: int = YanIs.kese()
		yi._hal = YanIs.Hal.OYUN
		await yi._bitir(99, true)
		ilk.append(YanIs.kese() - once)
	_bak("odul geri sarilir", ilk == [24, 1, 24] and yi.yildiz() == 3, ilk)
	yi.queue_free()
	await _bekle(0.3)


func _m_kapali() -> void:
	var acik := [true]
	var yi := await _kur_bekle("tufek", Transform3D(Basis(), Vector3(0, 0, 60)), {"ad": "kapali", "saat": func() -> bool: return acik[0]})
	acik[0] = false
	await _bas_e(yi._kimlik)
	_bak("kapali saatte baslamaz", not YanIs.oynaniyor(get_tree()) and not yi.oyna())
	await _bekle(0.8)
	_bak("kapali alan kalkti", yi._govde == null or yi._govde.collision_layer == 0)
	acik[0] = true
	_koy(yi, Vector3(3.9, 0, 4.6), Vector3(3.9, 0.9, 2.6))
	await _bekle_ki(func() -> bool: return is_instance_valid(yi._govde) and yi._govde.collision_layer == 2, 20.0)
	_bak("acilinca geri geldi", yi._govde != null and yi._govde.collision_layer == 2)
	player.global_position = yi.to_global(Vector3(0, 0.05, 30))
	_bak("uzaktan oyna baslamaz", not yi.oyna() and _mg() == null)
	yi.queue_free()
	await _bekle(0.2)
	# Tek dekor: iki nokta 41 m arayla, oyuncu arada
	var a: Node3D = YanIs.kur(ev, "kilic", Transform3D(Basis(), Vector3(-20, 0, 60)), {"ad": "tek_a"})
	var b: Node3D = YanIs.kur(ev, "tufek", Transform3D(Basis(), Vector3(21, 0, 60)), {"ad": "tek_b"})
	var en := 0
	for x: float in [-12.0, 0.0, 4.0, 14.0, 21.0, 8.0, -10.0]:
		player.global_position = Vector3(x, 0.05, 70)
		player.face(Vector3(x, 1.5, 90))
		await _bekle(1.6)
		en = maxi(en, int(a._ortam != null) + int(b._ortam != null))
		if x == 21.0:
			_bak("tek dekor: yakindaki", b._ortam != null and a._ortam == null)
	_bak("tek dekor", en == 1 and a._ortam != null, "en cok %d" % en)
	a.queue_free()
	b.queue_free()
	await _bekle(0.3)
	# Top sürerken komşu noktanın E'si susar
	var top_ := await _kur_bekle("top", Transform3D(Basis(), Vector3(0, 0, 60)), {"ad": "komsu_top"})
	var kz := Props.interactable(ev, "mg:cauldron", Vector3.ONE, Vector3(6, 0.8, 62))
	top_.oyna()
	await _bekle(0.6)
	_bak("komsu susar", YanIs.oynaniyor(get_tree()) and kz.get_meta("interact_id") == "")
	top_.iptal()
	_bak("komsu geri", kz.get_meta("interact_id") == "mg:cauldron")
	top_.queue_free()
	kz.queue_free()
	await _bekle(0.3)


## Aynı E alanına bağlı iki nokta: tek ödül, tek bildirim
func _m_ikiz() -> void:
	Props.interactable(ev, "mg:haggle_urban", Vector3(1.8, 1.4, 1.2), Vector3(0, 0.8, 60)).name = "IkizTezgah"
	var a: Node3D = YanIs.kur(ev, "pazarlik", Transform3D(Basis(), Vector3(0, 0, 60)), {"ad": "urban_gulle", "mevcut": true})
	var b: Node3D = YanIs.kur(ev, "pazarlik", Transform3D(Basis(), Vector3(0, 0, 60.5)), {"ad": "urban_gulle", "mevcut": true})
	_bak("bagla ikinciyi kurmaz", YanIs.bagla(ev, ev).is_empty())
	var olay := []
	for n: Node3D in [a, b]:
		n.bitti.connect(func(_a, p, _c, o) -> void: olay.append([p, o]))
	player.global_position = Vector3(0, 0.05, 62)
	player.face(Vector3(0, 0.8, 60))
	await _bekle(1.0)
	_bak("ikiz haritada tek", YanIs.noktalar(get_tree()).size() == 1)
	var once: int = YanIs.kese()
	await _bas_e("mg:haggle_urban")
	await _bekle(0.5)
	var mg := _mg()
	mg._sahne_topla()
	mg.finish(50, true)
	await _bekle(1.2)
	_bak("ikiz tek odul", olay == [[50, 12]] and YanIs.kese() - once == 12, "%s kese+%d" % [olay, YanIs.kese() - once])
	for n in [a, b, ev.get_node("IkizTezgah")]:
		n.queue_free()
	await _bekle(0.3)


## Yan sahne ve eşya görevleri
func _m_gorev() -> void:
	GameState.flags.erase("envoy_heard")
	Props.interactable(ev, "ev:envoy", Vector3.ONE, Vector3(0, 0.8, 60)).name = "Elci"
	Props.interactable(ev, "kadri", Vector3.ONE, Vector3(4, 0.8, 60)).name = "KadriAlani"
	GameState.bag = ["phone", "tape", "chickpeas"] as Array[String]
	player.global_position = Vector3(0, 0.05, 63)
	var l: Array = YanIs.bagla(ev, ev)
	son = []
	l[0].bitti.connect(func(a: String, p: int, k: bool, o: int) -> void: son = [a, p, k, o])
	var n: Array = YanIs.noktalar(get_tree())
	_bak("gorev haritada", l.size() == 1 and n.size() == 2 and n[0]["tur"] == "gorev" and not n[0]["bitti"] and n[1]["tur"] == "esya" and "tape" in n[1]["esya"],
		n.map(func(x) -> String: return "%s:%s %s" % [x["tur"], x["ad"], x["isim"]]))
	await _bekle(0.8)
	GameState.flags["envoy_heard"] = true
	await _bekle_ki(func() -> bool: return not son.is_empty(), 3.0)
	_bak("gorev bitti", son == ["gorev", 100, true, 4], son)
	l[0].queue_free()
	await _bekle(0.2)


## Kol: gerçek düğme ve eksen olaylarıyla başlat, vur, ateş et (Xbox düzeni: X etkileşim, RT vur/ateş, LT nişan)
func _dugme(b: JoyButton) -> void:
	for bas: bool in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = bas
		Input.parse_input_event(e)
		await _bekle(0.1)


func _eksen(a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)


func _m_kol() -> void:
	var yi := await _kur_bekle("kilic", Transform3D(Basis(), Vector3(0, 0, 60)), {"ad": "kol_kilic"})
	await _dugme(JOY_BUTTON_DPAD_UP)
	await _bekle_ki(func() -> bool: return player.focus_id == yi._kimlik, 4.0)
	yi._istem_yaz()
	_bak("kol istemi", GameState.pad and hud.prompt_text().begins_with("X · "), hud.prompt_text())
	await _dugme(JOY_BUTTON_X)
	await _bekle(1.5)
	_bak("kol: kilic basladi", yi._hal == YanIs.Hal.OYUN and player.combat)
	var vur := [0]
	for d in hud.get_children():
		if d is Duel:
			d.bot_idle = true
			d.swung.connect(func(_y, _s, _e) -> void: vur[0] += 1)
	for i in 5:
		_eksen(JOY_AXIS_TRIGGER_RIGHT, 1.0)
		await _bekle(0.15)
		_eksen(JOY_AXIS_TRIGGER_RIGHT, 0.0)
		await _bekle(0.7)
	_bak("kol: kilic vurur", vur[0] > 0, "%d vurus" % vur[0])
	yi.iptal()
	yi.queue_free()
	await _bekle(0.5)
	yi = await _kur_bekle("tufek", Transform3D(Basis(), Vector3(0, 0, 60)), {"ad": "kol_tufek"})
	await _bekle_ki(func() -> bool: return player.focus_id == yi._kimlik, 4.0)
	await _dugme(JOY_BUTTON_X)
	await _bekle(2.5)
	_bak("kol: tufek basladi", yi._hal == YanIs.Hal.OYUN and yi.has_node("TufekAtisi"))
	var ates := [0]
	for h in yi.find_children("*", "Handgun", true, false):
		h.fired.connect(func(_x) -> void: ates[0] += 1)
	_eksen(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await _bekle(1.5)
	_eksen(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _bekle(1.5)
	_eksen(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_eksen(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_bak("kol: tufek ates eder", ates[0] == 1, "%d atis" % ates[0])
	yi.iptal()
	yi.queue_free()
	await _bekle(0.5)
	yi = await _kur_bekle("top", Transform3D(Basis(), Vector3(0, 0, 60)), {"ad": "kol_top"})
	await _bekle_ki(func() -> bool: return player.focus_id == yi._kimlik, 4.0)
	await _dugme(JOY_BUTTON_X)
	await _bekle(1.0)
	var c := yi.find_children("*", "CannonCrew", true, false)
	_bak("kol: top basladi", yi._hal == YanIs.Hal.OYUN and c.size() == 1)
	if c.size() == 1:
		var ilk: String = c[0].state
		player.global_position = c[0].supplies["powder"] + Vector3(0, 0.05, 0.8)
		player.face(c[0].supplies["powder"])
		await _bekle(1.2)
		await _dugme(JOY_BUTTON_X)
		await _bekle(1.0)
		_bak("kol: barut alindi", c[0].state != ilk or c[0].get("carrying") not in [null, ""], "%s -> %s" % [ilk, c[0].state])
	yi.iptal()
	yi.queue_free()
	await _bekle(0.3)


## Gerçek ordugâh (24o, 43o, 25'in serbest gezisi) görüntüsüz kurulur: üç talime yer var mı, arama ne kadar sürüyor
func _m_ordugah() -> void:
	ev.get_child(0).queue_free()      # düz zemin
	var d := CampDay.new()
	d.in_world = false
	ev.add_child(d)
	await _bekle(6.0)
	player.global_position = CampDay.KADRI_FRONT + Vector3(0.8, 1.0, 2.0)
	player.global_position.y = CampDay.height(player.global_position.x, player.global_position.z) + 0.05
	d.serbest_ac(ev)
	await _bekle(1.0)
	_bak("ordugah: hazir uc nokta", YanIs.noktalar(get_tree()).size() >= 3, YanIs.noktalar(get_tree()).map(func(x) -> String: return x["ad"]))
	var t0 := Time.get_ticks_usec()
	var g: Dictionary = YanIs.Yer.kisiler(get_tree())
	var kac := 0
	for v: Array in g.values():
		kac += v.size()
	_yaz("YANIS olcu ordugah kisi listesi %d kisi %.1f ms" % [kac, (Time.get_ticks_usec() - t0) / 1000.0])
	var kacin := MEYDAN
	var yerler: Array[Vector3] = []
	for t: String in ["kilic", "tufek", "top"]:
		t0 = Time.get_ticks_usec()
		var hep: Variant = await YanIs.yer_bul(ev, t, player.global_position, 240.0 if t == "top" else 130.0, 0.0, kacin)      # tek solukta: işlemci süresi
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var k0 := Engine.get_process_frames()
		var t1 := Time.get_ticks_msec()
		var yr: Variant = await YanIs.yer_bul(ev, t, player.global_position, 240.0 if t == "top" else 130.0, 2.0, kacin)
		_bak("ordugah: " + t, yr != null and hep == yr and not kacin.any(func(a: Rect2) -> bool: return a.has_point(Vector2(yr.origin.x, yr.origin.z))) \
				and not yerler.any(func(q: Vector3) -> bool: return q.distance_to(yr.origin) < 55.0), "%s yon=%.2f uzaklik=%.0f m, islemci %.0f ms, yayilinca %d ms %d kare" % [yr.origin if yr != null else "yok",
			yr.basis.get_euler().y if yr != null else 0.0, player.global_position.distance_to(yr.origin) if yr != null else 0.0, ms, Time.get_ticks_msec() - t1, Engine.get_process_frames() - k0])
		if yr != null:
			YanIs.kur(ev, t, yr, {"ad": "ord_" + t})
			yerler.append(yr.origin)
