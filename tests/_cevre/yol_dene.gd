extends "res://tests/_cevre/yol_p3_tam.gd"
## YOL BOTU: 24o'nun bitişinden 25'in ilk sözüne kadar oyunu oyuncunun gözünden, gerçek tuşla yürüyerek oynar ve yolun yedi hâlini
## sınar. Yol açık/kapalı kuralı zorlanmaz: ekranda koşan oyunda nasılsa öyle.
##   bash C:/oyun/arac/yolbot.sh        (dört ayrı açılış, aynı kayıt klasörü: 1, 4, 2, 5; --asama=3: 43O.2, aranan Tolga)
## --asama=1  24o biter → ateş → 43o (otağdaki görev bölümün kendi botuyla oynanır) → çadır → 25 → mutfak, ilk söz      (1. hâl)
##            menü sayfaları, "Yolun başına dön" (6), yuvaya yazma
## --asama=4  1'in yazdığı yuvadan açma (4), yolda pencere kapatma (3'ün ilk yarısı)
## --asama=2  "Devam et" (3), yolda ana menüye çıkıp devam (2), "Yolu geç"
## --asama=5  yol parçası olmayan eski kayıt (5), Vaka Dosyası'ndan geri dönüş (7), girdap satırı (küçük sahte bölümlerle),
##            tablonun tarihleri
## --asama=6  25'in sonu → çadır → 32o (yol_p3_tam.gd _d)
## --asama=tarih  yalnız tarihler (başsız koşar)
## --film[=sn]    oyuncunun gözünden sıralı kareler (varsayılan 2 sn'de bir): D:/oyun_gecici/yol/film_<asama>/NNN_<sn>.jpg; her karede ekranda
##            yazan hedef, istem, söz ve oyuncunun yeri "FILM …" satırında (yolbot.sh: FILM=2)
## Satırlar "YP …"; kareler C:/oyun/kare/ajan/acikdunya/
const KARE := "C:/oyun/kare/ajan/acikdunya/"
const GIRDAP_M := "res://tests/_cevre/yol_sahte/chapter24o.tscn"
const GIRDAP_N := "res://tests/_cevre/yol_sahte/chapter43o.tscn"
var surucu := false
var asama := "1"
var kareler: PackedFloat32Array = []      # yürüyüş sırasında kare süreleri (ms)
var perde := -1.0                          # izlenen kararma: bölüm bitişinden serbest kalışa en koyu an (-1: izlenmiyor)
var onek := ""
var film := 0.0                            # sn: 0 kapalı
var _film_t := 0.0
var _film_no := 0
var _film_yaziyor := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asama="):
			asama = a.trim_prefix("--asama=")
		elif a.begins_with("--film"):
			film = maxf(0.25, a.trim_prefix("--film").trim_prefix("=").to_float()) if a.contains("=") else 2.0
	if surucu:
		LoadingScreen._iz = 200      # örtünün altında 200 ms'yi geçen her boşluğun kaynağı "YUKLEMEIZ …" satırında
		process_mode = Node.PROCESS_MODE_ALWAYS
		t0 = Time.get_ticks_msec()
		_kos.call_deferred()
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var r: Node = load("res://tests/_cevre/yol_dene.gd").new()      # sahne değişince ölmesin
	r.surucu = true
	get_tree().root.add_child.call_deferred(r)


func _process(d: float) -> void:
	if not surucu:
		return
	super(d)
	_film_adim(d)
	var sc := get_tree().current_scene
	if sc == null or not "hud" in sc or not is_instance_valid(sc.hud):
		return
	if perde >= 0.0:
		if perde < 0.05 and sc.hud._fade.color.a >= 0.05:
			_yaz("KARARMA başladı", [sc.name, "evre", Y.evre(), "sonuç", GameState.son_sonuc, "faz", sc.get("phase"), "kural", is_instance_valid(Y._d) and is_instance_valid(Y._d._kural)])
		perde = maxf(perde, sc.hud._fade.color.a)
	if Input.is_action_pressed("move_forward"):
		kareler.append(d * 1000.0 / maxf(Engine.time_scale, 0.01))
	# 43o'nun ortası bölümün kendi botuyla oynanır; son sözler gerçek hızında (yoksa bölüm bot raporu verip oyunu kapatır)
	if GameState.autotest and "phase" in sc and sc.phase == "end":
		GameState.autotest = false
		Engine.time_scale = 1.0


## Sıralı kare: gerçek saatle, oyunun hızı değişse de
func _film_adim(d: float) -> void:
	if film <= 0.0 or DisplayServer.get_name() == "headless":
		return
	_film_t += d / maxf(Engine.time_scale, 0.01)
	if _film_t < film or _film_yaziyor:
		return
	_film_t = 0.0
	_film_yaziyor = true
	await RenderingServer.frame_post_draw
	_film_yaziyor = false
	var kl := "D:/oyun_gecici/yol/film_%s/" % asama
	if _film_no == 0:
		DirAccess.make_dir_recursive_absolute(kl)
		for f in DirAccess.get_files_at(kl):
			DirAccess.remove_absolute(kl + f)
	var sn := (Time.get_ticks_msec() - t0) / 1000.0
	var im := get_viewport().get_texture().get_image()
	im.resize(1280, 720, Image.INTERPOLATE_BILINEAR)
	im.save_jpg(kl + "%03d_%05.1f.jpg" % [_film_no, sn], 0.85)
	var sc := get_tree().current_scene
	var o := []
	if sc != null and "hud" in sc and is_instance_valid(sc.hud) and "player" in sc and is_instance_valid(sc.player):
		o = [sc.name, "hedef", sc.hud._objective.text, "istem", sc.hud.prompt_text(), "söz", (sc.hud.simdiki as Dictionary).get("anahtar", "") if sc.hud.line_open else "",
			"yer", sc.player.global_position.snappedf(0.1), "donuk", sc.player.frozen, "karartma", snappedf(sc.hud._fade.color.a, 0.01),
			"işaret", _isaretler(sc.hud), "olay", Y._d._kars.canli() if is_instance_valid(Y._d) and is_instance_valid(Y._d._kars) else ""]
	print("FILM %03d %5.1f " % [_film_no, sn], o)
	_film_no += 1


static func _isaretler(hud: Hud) -> Array:
	return hud.marker.choices.map(func(c: Dictionary) -> String: return str(c["ad"])) if hud.marker else []


## Yolda çıkan karşılaşmalar (adı, kaç saniyelik yolda) toplanır
var olaylar: Array = []

func _olay_dinle() -> void:
	if is_instance_valid(Y._d._kars):
		Y._d._kars.basladi.connect(func(a: String, _n: Node3D) -> void: olaylar.append([a, snappedf(Y._d._t, 0.1)]))


## Dünya daha taşınamazken durakta: E istemi yok, kısa yazı var, E dinlendirmez; dünya hazır olunca istem gelir
func _hazir_degil(m: Node) -> void:
	var pl: Player = m.player
	var ww: Array = get_tree().get_nodes_in_group("world_walk").filter(func(w: Node) -> bool: return m.is_ancestor_of(w))
	if ww.is_empty() or not is_instance_valid(Y._d._govde):
		_yaz("b dünya hazır değil denemesi yapılamadı", [ww.size(), is_instance_valid(Y._d._govde)])
		return
	Y._d._govde.queue_free()
	pl.zone_focus = ""
	ww[0].done = false
	await _bek(0.8)
	_bak("b dünya hazır değil: E istemi yok, neden yazıyor", pl.focus_id != Y.ODAK and m.hud.prompt_text() == tr("UI_YOL_WAIT"), [pl.focus_id, m.hud.prompt_text()])
	await _cek("b_bekle")
	await _tus("interact")
	await _bek(0.5)
	_bak("b dünya hazır değil: E uyutmaz", Y.evre() == 1 and not Y._d._mesgul, Y.evre())
	ww[0].done = true
	await _kadar(func() -> bool: return pl.focus_id == Y.ODAK, 3.0)
	_bak("b dünya hazır olunca istem geldi", pl.focus_id == Y.ODAK and m.hud.prompt_text() != tr("UI_YOL_WAIT"), [pl.focus_id, m.hud.prompt_text()])


## İsteğe bağlı iş başlayıp bırakılınca yolun hedefi ve öbür işlerin işaretleri geri gelir
func _is_birak(m: Node) -> void:
	var l := get_tree().get_nodes_in_group("yan_is").filter(func(y: Node) -> bool: return y.tur == "okculuk")
	if l.is_empty():
		_yaz("f okçuluk yok")
		return
	var once := [m.hud._hedef_ham, _isaretler(m.hud)]
	var yer: Transform3D = m.player.global_transform
	l[0]._baslat()
	await _bek(0.6)
	l[0].iptal()
	await _bek(0.4)
	m.player.global_transform = yer
	_bak("f iş bırakılınca hedef ve işaretler geri geldi", [m.hud._hedef_ham, _isaretler(m.hud)] == once and not m.player.frozen, [once, m.hud._hedef_ham, _isaretler(m.hud)])


func _cek(ad: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(KARE + onek + ad + ".jpg", 0.9)


func _tus(ad: String) -> void:
	for on: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = ad
		e.pressed = on
		e.strength = 1.0 if on else 0.0
		Input.parse_input_event(e)
		for i in 3:
			await get_tree().process_frame


func _sc() -> Node:
	return get_tree().current_scene


## Yürürken ölçülen kareler: ortanca, yüzde 95, en uzun
func _kare_yaz(ad: String) -> void:
	if kareler.is_empty():
		return
	var k := kareler.duplicate()
	k.sort()
	_yaz(ad + " KARE ms: ortanca %.1f, yüzde 95 %.1f, en uzun %.1f (%d kare)" % [k[k.size() / 2], k[int(k.size() * 0.95)], k[-1], k.size()])
	kareler.clear()


## Ortanın betiği: menüyü açar, verilen yazıların düğmelerine sırayla basar, her sayfanın karesini çeker
func _menu(ad: String, basilacak: Array) -> void:
	var hud: Hud = _sc().hud
	hud._set_paused(true)
	await _kadar(func() -> bool: return hud._menu != null, 5.0)
	await _bek(0.4)
	await _cek(ad + "_0")
	for i in basilacak.size():
		var yazi := String(basilacak[i])
		if hud._menu == null:
			_bak(ad + " menü açık", false, yazi)
			return
		if yazi == "↓":      # sayfa aşağı kayar
			for s: ScrollContainer in hud._menu.find_children("*", "ScrollContainer", true, false):
				s.scroll_vertical = 100000
			await _bek(2.2)
		else:
			var b: Button = null
			for x: Button in hud._menu.find_children("*", "Button", true, false):
				if x.text.begins_with(yazi) and not x.disabled and not x.is_queued_for_deletion():
					b = x
					break
			_bak("%s \"%s\" düğmesi" % [ad, yazi], b != null)
			if b == null:
				hud._menu.picked.emit("resume", 0)
				break
			b.pressed.emit()
			await _bek(0.5)
		if not is_instance_valid(hud):      # ana menüye çıkıldı
			return
		if hud._menu != null and is_instance_valid(hud._menu):
			await _cek("%s_%d" % [ad, i + 1])
	await _bek(0.3)


## Dinlenme yerinde gerçek E; yeni bölüm oynanana dek bekler, süreleri yazar
func _uyu(m: Node, on: String, n_ad: String) -> Node:
	var pl: Player = m.player
	await _kadar(func() -> bool: return pl.focus_id == Y.ODAK and m.hud.prompt_text() != "", 4.0)
	await _bek(0.4)
	_bak(on + " durakta istem", pl.focus_id == Y.ODAK and m.hud.prompt_text() != "", [pl.focus_id, m.hud.prompt_text(), pl.global_position])
	await _cek(on + "_durak")
	_kare_yaz(on + " yürüyüş")
	var G: GDScript = load("res://scripts/acikdunya/ortulu_gecis.gd")
	var t1 := Time.get_ticks_msec()
	en_uzun = 0
	await _tus("interact")
	await _bek(1.4)
	await _cek(on + "_dinlen")
	await _bek(1.6)
	if is_instance_valid(m) and _sc() == m:
		await _cek(on + "_dinlen2")
	var ok := await _acildi(n_ad, 200.0)
	var t2 := Time.get_ticks_msec()
	await _kadar(func() -> bool: return G.suren() == null, 60.0)
	_bak(on + " geçti", ok, _sc().name if _sc() else "?")
	_yaz(on + " SÜRE: E'den bölüm hazıra %d ms, örtü kalkana %d ms, EN UZUN KARE %d ms, dünya taşındı %s" % [t2 - t1, Time.get_ticks_msec() - t1, en_uzun, Emanet.olcum])
	return _sc()


func _acildi(n_ad: String, en: float) -> bool:
	return await _kadar(func() -> bool:
		var sc := _sc()
		return sc != null and is_instance_valid(sc) and sc.scene_file_path.get_file() == n_ad + ".tscn" and sc.is_node_ready() and not GameState.changing, en)


## Kayıttan açılan bölüm: eski sahne gidene, yenisi gelene dek
func _yukle(d: Dictionary, n_ad: String, bolum := -1) -> Node:
	var eski := _sc()
	var t := Time.get_ticks_msec()
	GameState.load_run(d, bolum)
	var ok := await _kadar(func() -> bool: return _sc() != eski and _sc() != null, 450.0)
	ok = ok and await _acildi(n_ad, 200.0)
	await _kadar(func() -> bool: return GameState._loader == null or not is_instance_valid(GameState._loader) or not GameState._loader.visible, 30.0)
	# Kurulumdan sonraki ilk kare saniyeler sürebilir, süre tek karede dolar: perde gerçekten silinsin, ardından 12 kare çizilsin
	await _kadar(func() -> bool: return not GameState.get_children().any(func(x: Node) -> bool: return x is LoadingScreen), 60.0)
	for i in 12:
		await get_tree().process_frame
	await _bek(1.0)
	_yaz("%s yüklendi %d ms" % [n_ad, Time.get_ticks_msec() - t], ok)
	return _sc()


## Aynı bölüm bugünkü yükleme perdesiyle kaç sn'de açılıyor (dosyalar bellekte: perdenin en iyi hâli)
func _perdeyle(ad: String) -> void:
	var eski := _sc()
	if eski == null or eski.scene_file_path.get_file() != ad + ".tscn":
		return
	var t := Time.get_ticks_msec()
	GameState.replay_scene()
	await _kadar(func() -> bool: return _sc() != eski and _sc() != null, 200.0)
	await _acildi(ad, 200.0)
	await _kadar(func() -> bool: return not GameState.get_children().any(func(x: Node) -> bool: return x is LoadingScreen), 60.0)
	_yaz("%s olağan perdeyle %d ms" % [ad, Time.get_ticks_msec() - t])


func _cadirda(ad: String, n: Node) -> void:
	var s: Dictionary = Y.satir()
	_bak(ad + ": 25 çadırın önünde, yolda uyandı", n != null and Y.evre() == 3 and s.get("id", "") == "43o>25"
		and _yer(n.player.global_position, s["cikis"]["yer"]) < 1.2 and not n.player.frozen, [Y.evre(), n.player.global_position if n else "", n.hud._objective.text if n else ""])


static func _yer(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _kos() -> void:
	DirAccess.make_dir_recursive_absolute(KARE)
	Y = GameState.yol_gd()
	var T: GDScript = load("res://scripts/acikdunya/yol_tablo.gd")
	_yaz("tablo", T.satirlar().map(func(s: Dictionary) -> String: return s["id"]))
	GameState.settings["playtest"] = false
	GameState.settings["yol"] = true
	if asama == "tarih":
		_tarih(T)
	else:
		_bak("oyunda yol açık (zorlanmadan)", Y.acik_mi() and Y.zorla == -1)
		GameState.flags["siege_side"] = "O"
		match asama:
			"1":
				await _bir(T)
			"4":
				await _dort()
			"2":
				await _iki()
			"5":
				await _bes(T)
			"3":
				await _uc(T)
			"6":
				onek = "6_"
				parca = "DE"
				await _d(T, await _baslat("chapter25", "yol_p3_25.gd"))
				await _perdeyle("chapter32o")
			"isik":
				await _isik_bak()
	_yaz("SONUÇ asama=%s hata=%d %s" % [asama, hata, "PASS" if hata == 0 else "FAIL"])
	if asama == "4" and hata == 0:
		GameState.get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)      # yolda pencere kapandı (son kazanç burada yazılır)
	get_tree().quit(1 if hata else 0)


# ------------------------------------------------------------------ ışık: gök devralınırken görünüş sıçramasın

## Bakılan karenin ortalama parlaklığı (alt yarı: yer) ve ışığın o anki değerleri
func _isik_yaz(ad: String) -> float:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_jpg(KARE + "isik_" + ad + ".jpg", 0.9)
	im = im.get_region(Rect2i(0, im.get_height() * 11 / 20, im.get_width() * 3 / 5, im.get_height() * 9 / 20))
	im.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
	var yer := im.get_pixel(0, 0).get_luminance()
	var l: Array = []
	for d: DirectionalLight3D in _sc().find_children("*", "DirectionalLight3D", true, false):
		l.append([d.light_energy, d.visible, d.light_color.to_html(false), d.global_basis.z.normalized(), d.shadow_enabled, d.shadow_opacity, d.sky_mode, d.directional_shadow_max_distance])
	var e: Environment = null
	for w: WorldEnvironment in _sc().find_children("*", "WorldEnvironment", true, false):
		e = w.environment
	var A: GDScript = load("res://scripts/acikdunya/gun_akisi.gd")
	var a: Node = A.ornek if is_instance_valid(A.ornek) else null
	_yaz("isik %s yer %.3f" % [ad, yer], [l, [e.ambient_light_color.to_html(false), e.ambient_light_energy, e.tonemap_exposure, e.fog_density, e.adjustment_saturation, e.adjustment_contrast] if e else [],
		[a.saat, a.y, a._kaynak, a.kip, a._guc, a._kk] if a else "akış yok"])
	return yer


func _isik_bak() -> void:
	var m := await _baslat("chapter24o", "yol_p3_24o.gd")
	var pl: Player = m.player
	pl.global_position = Vector3(-12.2, pl.global_position.y, 4.5)      # görev bitmeden: durak yok, gök devralınmadı
	var once: Array = []
	for i in 4:
		pl.rotation.y = i * PI * 0.5
		pl.camera.rotation.x = -0.05
		await _bek(0.7)
		once.append(await _isik_yaz("once%d" % i))
	m.bitir()
	pl.rotation.y = 0.0
	for i in 3:
		await _bek(0.8)
		await _isik_yaz("gecis%d" % i)
	pl.global_position = Vector3(-12.2, pl.global_position.y, 4.5)
	for i in 4:
		pl.rotation.y = i * PI * 0.5
		pl.camera.rotation.x = -0.05
		await _bek(0.7)
		var y := await _isik_yaz("sonra%d" % i)
		_bak("isik yön %d: gök devralınınca yer kararmadı" % i, absf(y - once[i]) < 0.12 * maxf(once[i], 0.05), [once[i], y])


# ------------------------------------------------------------------ 1: yürüyerek, baştan sona

func _bir(T: GDScript) -> void:
	var s: Dictionary = T.kimlik("24o>43o")
	var m := await _baslat("chapter24o", "yol_p3_24o.gd")
	var pl: Player = m.player
	onek = "1_"
	perde = 0.0
	m.bitir()
	await _bek(0.7)
	await _cek("a_gorev_sonu")
	await _bek(1.2)
	_bak("1 24o bitti, EKRAN KARARMADI", perde < 0.05, perde)
	perde = -1.0
	_bak("1 oyuncu serbest, sahne aynı", not pl.frozen and _sc() == m and Y.evre() == 1, [Y.evre(), m.hud._objective.text])
	_bak("f isteğe bağlı işler işaretli", m.hud.marker.choices.size() == 2, _isaretler(m.hud))
	_olay_dinle()
	await _is_birak(m)
	var bas := pl.global_position
	await _yollar(pl, [Vector3(-8.0, 0, -1.0)])
	await _cek("b_serbest")
	_icerik("1 24o sonu")
	# Menü: sonucun kâğıdı ve şeması, sonra yolun başı
	await _menu("m", [tr("UI_YOL_CHART"), "↓", tr("UI_MENU_BACK"), tr("UI_YOL_RESTART")])
	await _bek(0.8)
	_bak("6 yolun başına dönüldü (yükleme yok)", _sc() == m and Y.evre() == 1 and _yer(pl.global_position, bas) < 0.8 and not get_tree().paused, [bas, pl.global_position])
	kareler.clear()
	await _yollar(pl, [Vector3(-8.0, 0, -1.0)])
	await _yuru(pl, s["durak"]["yer"], 1.0, 25.0, func() -> bool: return pl.zone_focus == Y.ODAK)
	await _hazir_degil(m)
	sozler.clear()
	var n := await _uyu(m, "c_ates", "chapter43o")
	pl = n.player
	_bak("1 43o'da ateşin başında kalktı", _yer(pl.global_position, s["cikis"]["yer"]) < 0.8 and not pl.frozen, pl.global_position)
	await _cek("d_baslik")
	_tek("43o", n)
	kareler.clear()
	await _yollar(pl, [Vector3(-7.0, 0, 1.0), Vector3(-3.0, 0, -8.0)])
	_bak("1 telsiz sürerken hedef boş değil", n.hud._hedef_ham != "", n.hud._hedef_ham)
	await _kadar(func() -> bool: return n.hud._hedef_ham == tr("UI_OBJ43O_OTAG"), 60.0)
	_yaz("1 hedef", n.hud._objective.text)
	await _yollar(pl, [Vector3(3.5, 0, -16.0)])
	await _cek("e_otaga")
	await _yollar(pl, [Vector3(3.0, 0, -30.0)])
	await _cek("e_otaga2")
	await _yuru(pl, s["varis"]["yer"], 0.4, 40.0, func() -> bool: return n.phase == "box")
	await _kadar(func() -> bool: return n.phase == "box", 20.0)
	_bak("1 otağda sahne başladı", n.phase == "box", [n.phase, pl.global_position])
	_kare_yaz("1 otağa yürüyüş")
	var tel := sozler.filter(func(x: Array) -> bool: return x[0].begins_with("D43O_")).slice(0, 6).map(func(x: Array) -> String: return x[0])
	_bak("1 telsizin altı sözü sırayla", tel == ["D43O_N_01", "D43O_N_02", "D43O_T_01", "D43O_N_03", "D43O_T_02", "D43O_N_04"], tel)
	await _bek(1.5)
	await _cek("f_otag")
	# Otağdaki görev: bölümün kendi botu
	var t := Time.get_ticks_msec()
	GameState.autotest = true
	Engine.time_scale = 3.0
	await _kadar(func() -> bool: return not GameState.autotest or n.phase == "end", 220.0)
	perde = 0.0
	var ok := await _kadar(func() -> bool: return Y.evre() == 1, 90.0)
	await _bek(0.7)
	GameState.autotest = false
	Engine.time_scale = 1.0
	_bak("1 43o oynandı (%d sn), bitti, kararmadı" % ((Time.get_ticks_msec() - t) / 1000), ok and _sc() == n and perde < 0.05, [GameState.chapter_outcomes.get(43, ""), Y.satir().get("id", ""), perde])
	perde = -1.0
	await _cek("g_gorev_sonu")
	await _bek(1.0)
	_bak("1 yeniden serbest", not pl.frozen, [n.hud._objective.text, _isaretler(n.hud)])
	_olay_dinle()
	GameState.flags["kese"] = 40
	await _menu("m2", [tr("UI_MENU_SAVE"), tr("UI_MENU_SLOT") % 1])
	n.hud._menu.picked.emit("resume", 0)
	await _bek(0.5)
	var yu := GameState.read_slot(1)
	_bak("4 yuvada sıradaki bölüm ve yol var", yu.has("sonraki") and yu.get("yol", {}).get("id", "") == "43o>25", yu.get("yol", {}))
	kareler.clear()
	await _yollar(pl, [Vector3(3.0, 0, -30.0), Vector3(-3.0, 0, -10.0)])
	await _cek("h_cadira")
	await _yollar(pl, [Vector3(-6.0, 0, 4.0), Vector3(-14.0, 0, 9.5)])
	s = T.kimlik("43o>25")
	await _yuru(pl, s["durak"]["yer"], 1.0, 40.0, func() -> bool: return pl.zone_focus == Y.ODAK)
	_bak("f yolda en az bir olay çıktı", not olaylar.is_empty(), olaylar)
	n = await _uyu(n, "i_cadir", "chapter25")
	await _mutfak("1", n, true)


# ------------------------------------------------------------------ 4: yuvadan açma; sonra yolda pencere kapanır, 2. aşama sürdürür

func _dort() -> void:
	onek = "4_"
	var n := await _yukle(GameState.read_slot(1), "chapter25")
	_cadirda("4 yuvadan", n)
	_bak("4 kese yuvadaki gibi", int(GameState.flags.get("kese", 0)) == 40, GameState.flags.get("kese"))
	await _cek("yuvadan")
	await _yuru(n.player, Vector3(-13.0, 0, 7.0), 3.0, 6.0)
	GameState.flags["kese"] = 47


## O noktanın çevresinde kim var, elinde ne işi var, hangi düğümün altında (elleri boş duran kişiyi bulmak için)
func _kimler(ad: String, sc: Node, yer: Vector3, r: float) -> void:
	for x: Node in sc.find_children("*", "Node3D", true, false):
		if not (x is Person or x is Soldier) or not x.is_visible_in_tree() or _yer(x.global_position, yer) > r:
			continue
		var ust := ""
		var k := x.get_parent()
		while k != null and k != sc:
			ust += "<" + String(k.name)
			k = k.get_parent()
		var rg: Variant = x.get("rig")
		_yaz(ad + " yakındaki kişi", [x.global_position.snappedf(0.1), rg.get("activity") if rg else "?", rg.get("lock") if rg else "?", x.get_meta("spk", ""), ust, x.get_meta_list()])


## 25: çadırdan mutfağa yürür, varınca başlık canlı görüntüde yazar, bölüm ilk sözünü söyler
func _mutfak(ad: String, n: Node, kare: bool) -> void:
	var pl: Player = n.player
	var s: Dictionary = Y.satir()
	_cadirda(ad, n)
	if kare:
		await _cek("j_kandil_gecesi")
		pl.rotation.y += PI * 0.5
		await _bek(0.3)
		await _cek("j_kandil_gecesi2")
		_tek("25", n)
	sozler.clear()
	perde = 0.0
	kareler.clear()
	await _yollar(pl, [Vector3(-13.0, 0, 7.0)])
	if kare:
		await _cek("k_mutfaga")
	await _yuru(pl, s["varis"]["yer"], 0.6, 40.0, func() -> bool: return Y.evre() == 0)
	_bak(ad + " mutfağa vardı", Y.evre() == 0, pl.global_position)
	_kare_yaz(ad + " mutfağa yürüyüş")
	await _bek(1.2)
	if kare:
		await _cek("l_varis_baslik")
	await _kadar(func() -> bool: return n.phase == "tray" and not sozler.is_empty(), 25.0)
	_bak(ad + " tepsi elde, 25'in İLK SÖZÜ", n.phase == "tray" and n.tray != null and not sozler.is_empty() and sozler[0][0] == "D25O_N_01", sozler.map(func(x: Array) -> String: return x[0]))
	_bak(ad + " yolda ve varışta kararma yok", perde < 0.05, perde)
	_kimler(ad, n, CampDay.KITCHEN_SPAWN, 4.5)
	perde = -1.0
	if kare:
		await _cek("n_ilk_soz")
	_bak(ad + " kayıttan yol kalktı", not GameState.read_auto().has("yol") and int(GameState.read_auto().get("chapter", 0)) == 25)


# ------------------------------------------------------------------ 2: kayıtlar

func _iki() -> void:
	onek = "2_"
	var au := GameState.read_auto()
	_bak("3 pencere yolda kapandı: kayıtta yol var", au.get("yol", {}).get("id", "") == "43o>25" and int(au.get("chapter", 0)) == 25, au.get("yol", {}))
	var n := await _yukle(au, "chapter25")
	_cadirda("3 pencereden sonra \"Devam et\"", n)
	_bak("3 son kazanılan akçe duruyor", int(GameState.flags.get("kese", 0)) == 47, GameState.flags.get("kese"))
	await _cek("a_devam")
	# 6: N'nin yolunda "Yolun başına dön"
	var bas: Vector3 = n.player.global_position
	await _yuru(n.player, Vector3(-13.0, 0, 7.0), 2.0, 6.0)
	await _menu("m", [tr("UI_YOL_RESTART")])
	await _bek(0.8)
	_bak("6 son yolda da başına döner", Y.evre() == 3 and _yer(n.player.global_position, bas) < 0.8, [bas, n.player.global_position])
	# 2: ana menüye çık, devam et
	await _menu("m2", [tr("UI_MENU_MAIN"), tr("UI_MENU_YES")])
	var ok := await _acildi("chapter1", 200.0)
	await _bek(2.0)
	await _cek("b_baslik_ekrani")
	_bak("2 yolda ana menüye çıkıldı", ok and Y.evre() == 0)
	n = await _yukle(GameState.read_auto(), "chapter25")
	_cadirda("2 ana menüden \"Devam et\"", n)
	_bak("2 akçe duruyor", int(GameState.flags.get("kese", 0)) == 47, GameState.flags.get("kese"))
	await _menu("m3", [tr("UI_YOL_SKIP")])
	await _kadar(func() -> bool: return Y.evre() == 0, 6.0)
	_bak("\"Yolu geç\" görevin yerine koydu", Y.evre() == 0, n.player.global_position)
	sozler.clear()
	await _kadar(func() -> bool: return not sozler.is_empty(), 20.0)
	_bak("\"Yolu geç\"ten sonra 25 başladı", n.phase == "tray" and not sozler.is_empty(), sozler.map(func(x: Array) -> String: return x[0]))


func _bes(T: GDScript) -> void:
	onek = "5_"
	# 5: yol parçası olmayan eski kayıt
	var yu := GameState.read_slot(1)
	yu.erase("yol")
	var n := await _yukle(yu, "chapter25")
	await _kadar(func() -> bool: return n.phase == "tray", 20.0)
	_bak("5 eski kayıt: 25 bugünkü gibi mutfakta açıldı", n.phase == "tray" and not Y.yolda() and _yer(n.player.global_position, CampDay.KITCHEN_SPAWN) < 1.5, n.player.global_position)
	await _cek("c_eski_kayit")
	# 7: Vaka Dosyası'ndan geri dönüş (FinalReview → rewind_to)
	GameState.review_goal = {"final": "time_repair", "step": "", "ch": 43}
	var eski := _sc()
	GameState.rewind_to(43)
	await _kadar(func() -> bool: return _sc() != eski and _sc() != null, 200.0)
	var ok := await _acildi("chapter43o", 200.0)
	n = _sc()
	await _kadar(func() -> bool: return not sozler.is_empty() and sozler[-1][0] == "D43O_N_01", 40.0)
	_bak("7 Vaka Dosyası'ndan 43o: yol çıkmadı, bölüm kendi başından", ok and not Y.yolda() and not n._yolda and n.player.frozen and _yer(n.player.global_position, Vector3(0.6, 0, -27.0)) < 1.0,
		[Y.evre(), n.player.global_position])
	await _cek("d_vaka_dosyasi")
	GameState.review_goal = {}
	await _girdap(T)
	_tarih(T)


## Girdap satırı (başka yıla atlayan geçiş): tabloda daha yok; küçük sahte bölümlerle: serbest kalırken karartma 0, girdap oynar,
## başlık bugünkü gibi karanlıkta, sıradaki bölüm yola karışmadan açılır
func _girdap(T: GDScript) -> void:
	T.deneme([{"id": "24o>43o", "m": "chapter24o", "sonuc": [], "n": "chapter43o", "n_yol": GIRDAP_N, "bitis": [25, 5, 9.0], "ortu": "girdap",
		"durak": {"tur": "kapi", "yer": Vector3(12, 0, 0), "r": 2.2, "yon": 0.0}, "emanet": "", "cikis": {"yer": Vector3(12, 0, 2), "yon": 0.4},
		"varis": {"yer": Vector3(21, 0, 2), "r": 3.0, "kart": "varis"}, "icerik": [], "yazi_m": "UI_YOL_REST", "yazi_n": "UI_OBJ43O_OTAG"}])
	var eski := _sc()
	GameState.change_scene(GIRDAP_M, false)
	await _kadar(func() -> bool: return _sc() != eski and _sc() != null and _sc().is_node_ready() and not GameState.changing, 60.0)
	var m := _sc()
	await _bek(0.5)
	perde = 0.0
	m.bitir("24O.1")
	await _bek(0.8)
	_bak("girdap: serbest, karartma 0", Y.evre() == 1 and perde < 0.05, [Y.evre(), perde])
	perde = -1.0
	await _yuru(m.player, Vector3(12, 0, 0), 1.8, 20.0, func() -> bool: return m.player.focus_id == Y.ODAK)
	await _bek(0.3)
	var gordu := [false]
	await _tus("interact")
	var ok := await _kadar(func() -> bool:
		gordu[0] = gordu[0] or not get_tree().root.find_children("*", "TimeVortex", true, false).is_empty()
		return _sc() != null and _sc() != m and _sc().scene_file_path == GIRDAP_N and _sc().kart_dondu, 60.0)
	_bak("girdap: zaman atlayışı oynadı, sıradaki bölüm bugünkü gibi açıldı", ok and Y.evre() == 0 and gordu[0], [Y.evre(), "girdap görüldü", gordu[0]])
	T._hepsi = []
	T._okundu = false


# ------------------------------------------------------------------ 3: 43O.2, aranan Tolga

func _uc(T: GDScript) -> void:
	onek = "3_"
	load("res://tests/_cevre/yol_p3_43o.gd").son = "43O.2"
	var m := await _baslat("chapter43o", "yol_p3_43o.gd")
	var s: Dictionary = T.kimlik("43o2>25")
	var pl: Player = m.player
	await _kadar(func() -> bool: return m.hud._fade.color.a < 0.01, 20.0)      # bölümün kendi açılış kararması bitsin
	await _bek(0.5)
	perde = 0.0
	m.bitir()
	await _bek(1.8)
	_bak("43O.2 serbest, kararmadı", not pl.frozen and Y.evre() == 1 and perde < 0.05, [Y.evre(), perde, m.hud._objective.text])
	perde = -1.0
	await _cek("a_kacis")
	_icerik("43O.2")
	var k: Node = Y._d._kural
	_bak("43O.2 yer kuralı kurulu, ordugâh yasak", is_instance_valid(k), k.durum() if is_instance_valid(k) else "")
	# Meydana çıkan görülür: nöbetçiler kovalar, yakalanan yolun başına bırakılır
	var gorulen := [0, 0]
	if is_instance_valid(k):
		k.kademe_degisti.connect(func(_a: int, y: int, _b: String) -> void: gorulen[0] = maxi(gorulen[0], y))
		k.yakalandi.connect(func(_b: String) -> void: gorulen[1] += 1)
	# Dökümhanenin arasına girmeden açık yerdeki en yakın askere doğru
	var asker: Node3D = null
	for x: Node in m.find_children("*", "", true, false):
		if x is Soldier and x.is_visible_in_tree() and x.global_position.z > -20.0 and (asker == null or _yer(x.global_position, pl.global_position) < _yer(asker.global_position, pl.global_position)):
			asker = x
	_yaz("43O.2 yürünen asker", asker.global_position if asker else "yok")
	await _yollar(pl, [Vector3(-20.5, 0, -21.0)])
	if asker:
		await _yuru(pl, asker.global_position, 3.0, 20.0, func() -> bool: return pl.frozen or gorulen[0] >= 3)
	await _cek("b_meydanda")
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 30000 and gorulen[1] == 0:
		await _bek(0.5)
		if gorulen[0] >= 4 and (Time.get_ticks_msec() - t) % 4000 < 600:
			await _cek("c_kovalama")
	_bak("43O.2 meydanda görülünce kovalandı", gorulen[0] >= 2, gorulen)
	await _kadar(func() -> bool: return not pl.frozen and m.hud._fade.color.a < 0.05, 20.0)
	_yaz("43O.2 yakalandıktan sonra", [pl.global_position, pl.frozen, Y.evre(), m.hud._objective.text])
	await _cek("d_sonra")
	await _yollar(pl, [Vector3(-24.5, 0, -12.0), Vector3(-25.5, 0, -1.0), Vector3(-25.5, 0, 9.5)])
	await _yuru(pl, s["durak"]["yer"], 1.0, 40.0, func() -> bool: return pl.zone_focus == Y.ODAK)
	var n := await _uyu(m, "e_cadir", "chapter25")
	_bak("43O.2 25'te çadırın önünde", Y.evre() == 3 and not is_instance_valid(Y._d._kural), n.player.global_position)
	await _cek("f_uyandi")
	perde = 0.0
	sozler.clear()
	await _yollar(n.player, [Vector3(-13.0, 0, 7.0)])
	await _yuru(n.player, s["varis"]["yer"], 0.6, 40.0, func() -> bool: return Y.evre() == 0)
	await _kadar(func() -> bool: return n.phase == "tray" and not sozler.is_empty(), 25.0)
	_kimler("43O.2", n, CampDay.KITCHEN_SPAWN, 4.5)
	_bak("43O.2 25 başladı", n.phase == "tray" and not sozler.is_empty() and perde < 0.05, [perde, sozler.map(func(x: Array) -> String: return x[0])])


# ------------------------------------------------------------------ tablonun tarihleri

## Satırın "bitis" anı ile iki bölümün vakti: geçmişe giden (girdapsız) satır, ateş başında gün atlayan satır, ekranda yazan
## günle (SIEGE_DATE_*, UI_CH*_SUB) takvimin günü tutmayan bölüm yakalanır
func _tarih(T: GDScript) -> void:
	var g := load("res://scripts/acikdunya/gok_takvimi.gd")
	for s: Dictionary in T.satirlar():
		var m := String(s["m"]).trim_prefix("chapter")
		var n := String(s["n"]).trim_prefix("chapter")
		var b: Array = s["bitis"]
		var bas: Array = g.bolum_vakti(m)
		var son: Array = [g.gun(b[0], b[1]), float(b[2])]
		var ne: Array = g.bolum_vakti(n)
		if bas.is_empty() or ne.is_empty():
			_bak("tarih %s: takvimde yok" % s["id"], false, [m, bas, n, ne])
			continue
		var saat := func(v: Array) -> float: return float(v[0]) * 24.0 + float(v[1])
		var gece: int = ne[0] - son[0]
		_bak("tarih %s: görev kendi başından sonra bitiyor" % s["id"], saat.call(son) >= saat.call(bas), [g.tarih_yazi(bas[0]), bas[1], g.tarih_yazi(son[0]), son[1]])
		_bak("tarih %s: sıradaki daha sonra (girdapsız)" % s["id"], saat.call(ne) > saat.call(son) or String(s.get("ortu", "")) == "girdap", [g.tarih_yazi(ne[0]), ne[1]])
		_bak("tarih %s: gün atlayan yolda uyunur" % s["id"], gece == 0 or String(s["durak"].get("tur", "")) != "ates", ["gece", gece, s["durak"].get("tur", "")])
		var ay: Array = g.tarih(ne[0])
		for k: String in ["SIEGE_DATE_%d" % n.to_int(), "UI_CH%s_SUB" % n.to_upper()]:
			var yazi := TranslationServer.get_translation_object("tr").get_message(k)
			if yazi == "" or yazi == k:
				_yaz("tarih %s: %s yok" % [s["id"], k])
				continue
			_bak("tarih %s: %s" % [s["id"], k], _gun_icinde(yazi, ay[0], g.AY_AD[ay[1]]), [yazi, g.tarih_yazi(ne[0])])


## "22–25 Mayıs 1453", "27 Mayıs 1453 · …": verilen gün yazının içinde mi
static func _gun_icinde(yazi: String, gun: int, ay: String) -> bool:
	var r := RegEx.create_from_string("(\\d+)(?:\\s*[–-]\\s*(\\d+))?\\s+" + ay)
	var e := r.search(yazi)
	if e == null:
		return false
	var a := e.get_string(1).to_int()
	return gun >= a and gun <= (e.get_string(2).to_int() if e.get_string(2) != "" else a)
