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
## --asama=7  17o'nun sonu → atla konağa → uyku → 18: yürü, ıslıkla atı çağır, köprüye sür
## --asama=tarih  yalnız tarihler (başsız koşar)
## --film[=sn]    oyuncunun gözünden sıralı kareler (varsayılan 2 sn'de bir): D:/oyun_gecici/yol/film_<asama>/NNN_<sn>.jpg; her karede ekranda
##            yazan hedef, istem, söz ve oyuncunun yeri "FILM …" satırında (yolbot.sh: FILM=2)
## Satırlar "YP …"; kareler C:/oyun/kare/ajan/acikdunya/
const KARE := "C:/oyun/kare/ajan/acikdunya/"
const GIRDAP_M := "res://tests/_cevre/yol_sahte/chapter24o.tscn"
const GIRDAP_N := "res://tests/_cevre/yol_sahte/chapter43o.tscn"
var surucu := false
var asama := "1"
var yarim := false                         # aşama başladı ama son adımına varmadı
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
	if pl.focus_id != Y.ODAK:      # kaldı (hata sayıldı); kuyruk uzun: gerisi de görülsün diye bot durağa konur
		var c: Dictionary = Y.satir().get("cikis", Y.satir()["durak"])
		pl.global_position = (c["yer"] as Vector3) + Vector3(0, 0.1, 0)
		pl.face((Y.satir()["durak"]["yer"] as Vector3) + Vector3(sin(float(c["yon"])), 1.2, cos(float(c["yon"]))))
		await _kadar(func() -> bool: return pl.focus_id == Y.ODAK, 6.0)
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
	# "9c+41": birden çok aşama tek açılışta (kuyruk uzun). Her biri kendi SONUÇ satırını yazar, sonuncusu toplamdır
	var liste := asama.split("+")
	var toplam := 0
	var ilk := {}
	for k: String in ["flags", "bag", "chapter_outcomes"]:
		ilk[k] = GameState.get(k).duplicate(true)
	for i in liste.size():
		asama = liste[i]
		get_tree().root.set_meta("yol_asama", asama)      # sahnenin kendi betiği hangi aşamada olduğunu buradan bilir (birleşik koşuda argüman hepsini taşır)
		hata = 0
		if i > 0:
			await _temizle(ilk)
		yarim = false
		await _asama_kos(T)
		if yarim:      # adımlardan biri hatayla kesilince kalanı hiç denenmiyor, aşama yine "PASS" yazıyordu
			_bak(asama + " sonuna kadar koştu", false, "yarıda kaldı")
		_yaz("SONUÇ asama=%s hata=%d %s" % [asama, hata, "PASS" if hata == 0 else "FAIL"])
		toplam += hata
	if liste.size() > 1:
		_yaz("SONUÇ asama=%s toplam hata=%d %s" % ["+".join(liste), toplam, "PASS" if toplam == 0 else "FAIL"])
	hata = toplam
	if asama == "4" and hata == 0:
		GameState.get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)      # yolda pencere kapandı (son kazanç burada yazılır)
	get_tree().quit(1 if hata else 0)


## Aşamalar arası: açık bölüm silinir, yol ve kayıt durumu baştaki hâline döner
func _temizle(ilk: Dictionary) -> void:
	perde = -1.0
	if is_instance_valid(Y._d):
		Y._d._sifirla()
	var s := _sc()
	if s != null:
		get_tree().current_scene = null
		s.queue_free()
	Engine.time_scale = 1.0
	await _bek(1.5)
	for k: String in ilk:
		GameState.set(k, ilk[k].duplicate(true))
	sozler.clear()
	kareler.clear()
	olaylar.clear()
	en_uzun = 0
	_film_no = 0


func _asama_kos(T: GDScript) -> void:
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
			"7":
				await _yedi(T)
			"8":
				await _sekiz()
			"9":
				await _dokuz("9.1", "chapter10z")
			"41":
				await _kirkbir()
			"7p":      # 17o'dan 18'e olağan yükleme perdesiyle: örtünün süresi bununla karşılaştırılır (ikisi de soğuk)
				await _baslat("chapter17o", "yol_p6_17o.gd")
				await _bek(20.0)
				var t0 := Time.get_ticks_msec()
				GameState.change_scene("res://scenes/chapter18.tscn")
				await _acildi("chapter18", 200.0)
				var t1 := Time.get_ticks_msec()
				await _kadar(func() -> bool: return not GameState.get_children().any(func(x: Node) -> bool: return x is LoadingScreen), 90.0)
				_yaz("17o'dan 18'e olağan perde: bölüm hazıra %d ms, perde kalkana %d ms" % [t1 - t0, Time.get_ticks_msec() - t0])
			"9b":
				await _dokuz("9.2", "chapter10b")
			"9c":
				await _dokuz("9.6", "chapter10")
			"9l":      # Dragan'ın peşinden lağım ağzına, merdivenden 10l'ye
				await _kapaliya("chapter9", "yol_p8_9.gd", "9.7", "chapter10l")
			"9a":      # Theodoros'un bayrağının ardında siperdeki geçide, 10a'ya
				await _kapaliya("chapter9", "yol_p8_9.gd", "9.5", "chapter10a")
			"9h":      # Lütfi'nin bayrağının ardında siperdeki geçide; 10h yükleme ekranıyla
				await _kapaliya("chapter9", "yol_p8_9.gd", "9.4", "chapter10h")
			"32":      # ışıklı ordugâhtan sur yanındaki çadıra; 32o yükleme ekranıyla
				await _kapaliya("chapter25", "yol_p3_25.gd", "25.1", "chapter32o")
			"67":      # otağın önünden kendi çadırına, uyku; 7 yükleme ekranıyla
				await _kapaliya("chapter6", "yol_p2_6.gd", "6a.1", "chapter7")
			"11b":
				GameState.flags["direnc"] = 1
				await _kapaliya("chapter11", "yol_p2_11.gd", "11.2", "chapter12b")
			"11":      # gece kendi çadırına, sabah otağa
				await _kapaliya("chapter11", "yol_p2_11.gd", "11.3", "chapter12")
			"isik":
				await _isik_bak()
			"parca":      # ortak yol parçaları bölümsüz ovada (yol_parca.gd); kareler parca_*.jpg
				OS.set_environment("KARE", KARE.trim_suffix("/"))
				var p: Node = load("res://tests/_cevre/yol_parca.tscn").instantiate()
				add_child(p)
				await p.bitti
				hata += p.hata
				p.queue_free()
			"37h":      # 37o'nun haritası (surun dışı)
				GameState.change_scene("res://scenes/chapter37o.tscn")
				_bak("37o açıldı", await _acildi("chapter37o", 300.0))
				await load("res://tests/_cevre/harita_kare.gd").new().bas(_sc(), false)
			"kase":
				await _kase_olc()


## Çorba kâsesi iki avuçta: avuçların yeri denenir (parmak çorbadan çıkmasın). Bölüm kurulmaz; her aday göğüste ve ağızda çekilir
func _kase_olc() -> void:
	var s := Node3D.new()
	add_child(s)
	var g := DirectionalLight3D.new()
	g.rotation = Vector3(-0.9, 0.5, 0)
	s.add_child(g)
	Props.solid(s, Vector3(20, 0.2, 20), Vector3(0, -0.1, 0), Color("8a7350"))
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("9fb4c4")
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.6
	s.add_child(we)
	var hud := Hud.new()
	s.add_child(hud)
	var pl := Player.new()
	s.add_child(pl)
	pl.global_position = Vector3(0, 0.05, 0)
	hud.set_fade(0.0)
	await _bek(2.0)
	pl.camera.rotation.x = -0.35
	var i := 0
	for a: Array in [[-0.03, 0.075, 0.34], [-0.055, 0.075, 0.34], [-0.055, 0.03, 0.4], [-0.07, 0.05, 0.4], [-0.045, 0.0, 0.46], [-0.06, 0.0, 0.42], [-0.08, 0.02, 0.36], [-0.05, 0.05, 0.5]]:
		var k := Node3D.new()
		EsyaModel.k38_el(k, "corba_kasesi")
		Props.strip_outlines(k)
		var t := Node3D.new()
		pl.camera.add_child(t)
		t.add_child(k)
		var kb: AABB = pl._yerel_kutu(k)
		var o := kb.get_center()
		var kol := Vector3(kb.size.x * a[2], 0, 0)
		var alt := Vector3(o.x, kb.position.y + a[0], o.z + a[1])
		pl.avuclarla(alt - kol, alt + kol, t)
		for d: Array in [["gogus", Vector3(0.0, -0.24, -0.5), 0.12], ["agiz", Vector3(0.0, -0.15, -0.37), 0.5]]:
			t.position = d[1]
			k.rotation.x = d[2]
			await _bek(0.8)
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.get_region(Rect2i(480, 400, 960, 680)).save_jpg(KARE + "kase_%d_%s.jpg" % [i, d[0]], 0.9)
		if i == 0:
			_yaz("kâsenin kutusu", kb)
		pl.release_both()
		t.queue_free()
		await _bek(0.3)
		i += 1
	s.queue_free()
	await _bek(0.5)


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


# ------------------------------------------------------------------ Haliç kıyısı: at, altın iz, konak

func _yedi(T: GDScript) -> void:
	onek = "7_"
	var m := await _baslat("chapter17o", "yol_p6_17o.gd")
	var pl: Player = m.player
	await _kadar(func() -> bool: return m.hud._fade.color.a < 0.01, 20.0)
	var y: Node3D = m.get_node_or_null("HalicYolu")
	await _kadar(func() -> bool: return y != null and y.hazir, 90.0)      # deneme bölümü perdesiz kuruyor: yol karelere yayılır
	_bak("7 kıyı yolu ve bağlı at kurulu", y != null and y.hazir and is_instance_valid(y.at) and y.at.kilit, y.olcum if y else "yok")
	if y == null or y.at == null:
		return
	await _bek(2.5)      # dünyanın çalısı yoldan 1 sn sonra çekilir
	_yol_acik(y, -1106.0, -500.0, "7 17o")
	perde = 0.0
	m.bitir()
	await _bek(1.8)
	_bak("7 17o bitti, kararmadı, serbest", not pl.frozen and Y.evre() == 1 and perde < 0.05, [Y.evre(), perde, m.hud._objective.text])
	perde = -1.0
	await _cek("a_safak")
	_bak("7 at işaretli ve açık", not y.at.kilit and _isaretler(_sc().hud).any(func(a: String) -> bool: return a.contains(tr("UI_YOL_HORSE"))), _isaretler(_sc().hud))
	_bak("7 altın iz çizildi", await _kadar(func() -> bool: return is_instance_valid(Y._d._tarif) and Y._d._tarif.yol_var(), 25.0), Y._d._tarif.kalan_m() if is_instance_valid(Y._d._tarif) else "yok")
	# Oyuncu gibi altın izi izler (düz çizgi top siperinin içinden geçiyor)
	if is_instance_valid(Y._d._tarif):
		var iz: PackedVector2Array = Y._d._tarif.yol().duplicate()
		_yaz("7 altın iz noktaları", Array(iz.slice(0, 8)).map(func(q: Vector2) -> Vector3: return y.dunya(Vector3(q.x, 0, q.y)).snappedf(0.1)))
		for q: Vector2 in iz.slice(1):
			if y.at.yer().distance_to(pl.global_position) < 16.0:
				break
			await _yuru(pl, y.dunya(Vector3(q.x, 0, q.y)), 1.8, 25.0, func() -> bool: return y.at.yer().distance_to(pl.global_position) < 14.0)
	await _bin(pl, y.at, "7 17o")
	await _cek("b_atta")
	if "--ikinci" in OS.get_cmdline_user_args():      # kısa deneme: yolun ilk yarısı atlanır, at konağa konur
		y.at.birak()
		y.at._yerles(y.nokta("konak")["yer"] + Vector3(9.0, 0, 9.0), 0.0)
		pl.global_position = y.at.yer() + Vector3(1.6, 0.4, 0)
		await _bek(1.0)
		await _bin(pl, y.at, "7 konakta")
	else:
		await _sur(y, y.at, -1106.0, -634.0, "7 konağa")
	await _cek("c_konakta")
	await _tus("interact")
	_bak("7 konakta attan indi", await _kadar(func() -> bool: return not pl.pinned, 8.0), [y.at.binili(), pl.focus_id, m.hud.prompt_text()])
	var s: Dictionary = Y.satir()
	await _yuru(pl, s["durak"]["yer"], 1.2, 40.0, func() -> bool: return pl.zone_focus == Y.ODAK)
	if "--yarim" in OS.get_cmdline_user_args():      # başsız kısa deneme: yalnız ilk yarı
		_bak("7 konakta uyku istemi", await _kadar(func() -> bool: return pl.focus_id == Y.ODAK and m.hud.prompt_text() != "", 6.0), [pl.focus_id, m.hud.prompt_text(), pl.global_position])
		return
	var n := await _uyu(m, "d_konak", "chapter18")
	pl = n.player
	y = n.get_node_or_null("HalicYolu")
	_bak("7 18'de konakta uyandı", Y.evre() == 3 and not pl.frozen and y != null and pl.is_on_floor(), [Y.evre(), pl.global_position, n.hud._objective.text])
	await _bek(1.5)
	await _cek("e_sabah")
	if y == null:
		return
	_yol_acik(y, -740.0, -110.0, "7 18")
	_bak("7 at konakta bağlı bekliyor", is_instance_valid(y.at) and not y.at.kilit, _isaretler(_sc().hud))
	perde = 0.0
	sozler.clear()
	_olay_dinle()      # 18'in karşılaşmaları yeni düğümdedir
	# Yaya: yol boyundaki yerler ve ilk karşılaşma
	Input.action_press("sprint")
	for z: float in [-606.0, -580.0, -555.0, -530.0, -505.0]:
		await _yuru(pl, y.dunya(Vector3(y.eksen_x(z), 0, z)), 2.5, 25.0)
	Input.action_release("sprint")
	_kare_yaz("7 18 kıyı yürüyüşü")
	await _cek("f_yolda")
	var ks = Y.dugum()._kars
	_yaz("7 olay arayışı", [snappedf(ks._sayac, 0.1), snappedf(ks._aralik, 0.1), ks._aday, ks._aday_n, ks._elenen.keys(), ks._kapali()] if is_instance_valid(ks) else "yok")
	# Islık: E basılı tutulur, at gelir
	var e: InputEvent = InputMap.action_get_events("interact")[0].duplicate()
	e.device = 0
	e.pressed = true
	Input.parse_input_event(e)
	var hal := func() -> Array: return [y.at._hal, y.at.son_at == y.at, pl.focus_id, y.at.kilit, y.at.girdi, _sc().hud.is_talking(), pl.pinned, pl.frozen, snappedf(y.at.yer().distance_to(pl.global_position), 0.1)]
	_yaz("7 ıslık basıldı", hal.call())
	await _bek(0.9)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	_yaz("7 ıslık bırakıldı", hal.call())
	var geldi := await _kadar(func() -> bool: return y.at.yer().distance_to(pl.global_position) < 5.0, 60.0)
	_bak("7 ıslığa at geldi", geldi, hal.call())
	await _cek("g_islik")
	await _bin(pl, y.at, "7 18")
	var iz2: PackedVector2Array = Y._d._tarif.yol().duplicate() if is_instance_valid(Y._d._tarif) else PackedVector2Array()
	_yaz("7 altın izin sonu", Array(iz2.slice(-8)).map(func(q: Vector2) -> Vector3: return y.dunya(Vector3(q.x, 0, q.y)).snappedf(0.1)))
	await _sur(y, y.at, -505.0, -92.0, "7 köprüye", func() -> bool: return not pl.pinned, iz2)
	await _cek("h_kopru")
	_bak("7 kıyıda en az bir olay çıktı", not olaylar.is_empty(), olaylar)      # olay 120 m önde kurulur: yolun sonunda bakılır
	_bak("7 görevin yerinde attan indi", await _kadar(func() -> bool: return not pl.pinned, 12.0), pl.global_position)
	await _izle(pl, y, iz2, func() -> bool: return Y.evre() == 0)      # kalan yol yaya, altın iz üstünde
	_bak("7 köprüye vardı", Y.evre() == 0, pl.global_position)
	await _bek(1.0)
	await _cek("i_varis")
	_bak("7 18 başladı: ilk söz ve hedef", await _kadar(func() -> bool: return n.phase == "build" and not sozler.is_empty() and n.hud._objective.text != "", 25.0), [n.phase, sozler.slice(0, 2), n.hud._objective.text])
	_bak("7 yolda ve varışta kararma yok", perde < 0.05, perde)
	_bak("7 bölüm sürerken at kilitli", y.at.kilit, "")
	await _bek(3.0)
	await _cek("j_basladi")
	perde = -1.0
	await _perdeyle("chapter18")      # olağan açılışın süresi: örtününkiyle aynı makinede, aynı anda karşılaştırılır


## 23 → 24 (Bizans): salondan çıkar, caddedeki eve girer, üç gece geçer, aynı şehirde kapıdan çıkıp alaya katılır
## Büyük harita açılır, kare alınır, kapanır; mini haritada doğru resim ve şehrin sokakları var mı
func _harita(m: Node, ad: String, sehir := true) -> void:
	await _kadar(func() -> bool: return m.hud.minimap.visible and (not sehir or not MapView.sokaklar().is_empty()), 20.0)
	await _bek(0.3)
	_bak(ad + " mini harita dünyanın resmini gösteriyor", m.hud.minimap._tex == MapView.texture() and (not sehir or not MapView.sokaklar().is_empty()),
		[MapView.v2, m.hud.minimap.visible, MapView.sokaklar(), m.hud.minimap._pos])
	m.hud.open_world_map()
	await _bek(0.8)
	await _cek(ad)
	m.hud._world_map._close()
	await _bek(0.4)


func _sekiz() -> void:
	onek = "8_"
	GameState.flags["siege_side"] = "B"
	var m := await _baslat("chapter23", "yol_p7_23.gd")
	var pl: Player = m.player
	await _kadar(func() -> bool: return m.hud._fade.color.a < 0.01, 150.0)
	perde = 0.0
	m.bitir()
	await _bek(2.2)
	_bak("8 23 bitti, kararmadı, serbest", not pl.frozen and Y.evre() == 1 and perde < 0.05, [Y.evre(), perde, m.hud._objective.text])
	perde = -1.0
	await _cek("a_salon")
	await _harita(m, "a_harita")
	var s: Dictionary = Y.satir()
	if s.is_empty():
		return
	var ev: Vector3 = s["durak"]["yer"]
	for p: Vector3 in [Vector3(-18.0, 0, -13.8), Vector3(-13.0, 0, -13.8), Vector3(-11.8, 0, -8.2), Vector3(-7.0, 0, -8.2), Vector3(-2.2, 0, -8.2)]:
		await _yuru(pl, p, 0.6, 60.0)
	await _cek("b_cadde")
	await _yuru(pl, ev, 0.7, 60.0, func() -> bool: return pl.zone_focus == Y.ODAK)
	pl.face(ev + Vector3(-1.2, 1.3, 0))
	var n := await _uyu(m, "c_ev", "chapter24")
	pl = n.player
	_bak("8 24'te evin kapısında", Y.evre() == 3 and not pl.frozen and pl.global_position.distance_to(ev) < 2.0, [Y.evre(), pl.global_position, n.hud._objective.text])
	perde = 0.0
	sozler.clear()
	await _bek(1.2)
	await _cek("d_sabah")
	_bak("8 sedye caddenin başında bekliyor", n.litter.visible and n.litter.global_position.distance_to(Vector3(0, 0, -24)) < 1.5, n.litter.global_position)
	for p: Vector3 in [Vector3(-0.4, 0, -8.0), Vector3(-1.9, 0, -16.0), Vector3(-1.9, 0, -20.5)]:
		await _yuru(pl, p, 1.0, 60.0, func() -> bool: return Y.evre() == 0)
	await _cek("e_alay")
	await _yuru(pl, Y.satir()["varis"]["yer"] if Y.yolda() else pl.global_position, 0.8, 30.0, func() -> bool: return Y.evre() == 0)
	_bak("8 alaya vardı", Y.evre() == 0, pl.global_position)
	_bak("8 24 başladı: sırık omuzda, ilk söz", await _kadar(func() -> bool: return n.phase == "carry" and pl.pinned and not sozler.is_empty(), 30.0), [n.phase, sozler.slice(0, 2)])
	_bak("8 yolda ve varışta kararma yok", perde < 0.05, perde)
	await _bek(2.0)
	await _cek("f_tasir")
	perde = -1.0


## 41o → 37o: talim meydanından çıkar, ovadaki çadırda uyur, ertesi gece aynı surun önünde büyük topun yanına yürür
func _kirkbir() -> void:
	onek = "41_"
	var m := await _baslat("chapter41o", "yol_p5_41.gd")
	var pl: Player = m.player
	await _kadar(func() -> bool: return m.hud._fade.color.a < 0.01, 30.0)
	await _bek(1.5)
	var sur0: Node = m.walls
	perde = 0.0
	m.bitir()
	await _bek(2.5)
	_bak("41 41o bitti, kararmadı, serbest", not pl.frozen and Y.evre() == 1 and perde < 0.05, [Y.evre(), perde, m.hud._objective.text])
	perde = -1.0
	await _cek("a_meydan")
	var s: Dictionary = Y.satir()
	if s.is_empty():
		return
	var cadir: Vector3 = s["durak"]["yer"]
	for p: Vector3 in [m.yard.at(Vector3(1.0, 0, 18.5)), Vector3(-56.0, 0, 158.0)]:
		await _yuru(pl, p, 1.2, 40.0)
	await _cek("b_ova")
	await _yuru(pl, cadir, 0.9, 40.0, func() -> bool: return pl.zone_focus == Y.ODAK)
	var n := await _uyu(m, "c_cadir", "chapter37o")
	pl = n.player
	_bak("41 37o'da çadırın önünde uyandı", Y.evre() == 3 and not pl.frozen and pl.is_on_floor() and _yer(pl.global_position, cadir) < 2.0, [Y.evre(), pl.global_position, n.hud._objective.text])
	_bak("41 sur taşındı, yeniden kurulmadı", n.walls == sur0, n.walls)
	perde = 0.0
	sozler.clear()
	await _bek(1.5)
	await _cek("d_gece")
	await _harita(n, "d_harita", false)
	_bak("41 bölük yerini almış", n.squad.size() > 0 and n.squad.all(func(a: Node3D) -> bool: return a.visible), n.squad.size())
	await _yuru(pl, Vector3(-20.0, 0, 145.0), 2.0, 90.0, func() -> bool: return Y.evre() == 0)
	await _cek("e_yolda")
	await _yuru(pl, s["varis"]["yer"], 0.9, 90.0, func() -> bool: return Y.evre() == 0)
	_bak("41 topun yanına vardı", Y.evre() == 0, pl.global_position)
	await _bek(1.0)
	await _cek("f_varis")
	_bak("41 37o başladı: ilk söz ve hedef", await _kadar(func() -> bool: return n.phase == "cymbal" and not sozler.is_empty() and n.hud._objective.text != "", 30.0), [n.phase, sozler.slice(0, 2), n.hud._objective.text])
	_bak("41 yolda ve varışta kararma yok", perde < 0.05, perde)
	await _bek(4.0)
	await _cek("g_basladi")
	perde = -1.0


## Sonraki bölüm kapalı yerde açılıyor (lağım, arşiv, otağ): durağa tarifin izinden yürür (varsa kişinin ardından), E, bölüm
## oyuncuyu kendi yerine koyar ve başlar
func _kapaliya(bolum: String, betik: String, sonuc: String, hedef: String) -> void:
	yarim = true
	onek = asama + "_"
	GameState.chapter_outcomes[6] = "6b.1" if sonuc == "9.5" else "6a.3"
	var m := await _baslat(bolum, betik)
	var pl: Player = m.player
	await _kadar(func() -> bool: return m.hud._fade.color.a < 0.01, 30.0)
	await _bek(2.0)
	perde = 0.0
	if bolum == "chapter25":
		m.bitir()
	else:
		m.bitir(sonuc)
	await _kadar(func() -> bool: return Y.evre() == 1 and not pl.frozen, 20.0)
	await _bek(1.5)
	_bak(asama + " serbest, kararmadı", not pl.frozen and Y.evre() == 1 and perde >= 0.0 and perde < 0.05, [Y.evre(), perde, m.hud._objective.text])
	perde = -1.0
	await _cek("a_serbest")
	var s: Dictionary = Y.satir()
	if s.is_empty():
		return
	var d: Dictionary = s["durak"]
	var ad := String((s.get("yoldas", {}) as Dictionary).get("kim", ""))
	var kim: Person = m.get_indexed(NodePath(ad)) if ad != "" else null
	await _bek(4.5)
	if kim != null:
		_bak(asama + " yol gösteren yürüyor", is_instance_valid(Y._d._yoldas), [kim.global_position, d["yer"]])
	var iz: PackedVector2Array = Y._d._tarif.yol() if is_instance_valid(Y._d._tarif) else PackedVector2Array()
	var alan := MapView.field(get_tree())
	var t := Time.get_ticks_msec()
	var en_uzak := 0.0
	var vardi := func() -> bool: return pl.zone_focus == Y.ODAK or pl.focus_id == Y.ODAK
	for i in range(1, iz.size() - 1):
		var q := alan.to_global(Vector3(iz[i].x, 0, iz[i].y))
		await _yuru(pl, q, 1.6, 60.0, vardi)
		if kim != null:
			en_uzak = maxf(en_uzak, _yer2(kim.global_position, pl.global_position))
		if i == iz.size() / 2:
			await _cek("b_yolda")
	await _yuru(pl, d["yer"], 1.0 if String(d["tur"]) != "ates" else 2.0, 60.0, vardi)
	_yaz("%s yürüyüş: %d m iz, %.0f sn" % [asama, int(_boy(iz)), (Time.get_ticks_msec() - t) / 1000.0])
	if kim != null:
		await _kadar(func() -> bool: return not is_instance_valid(Y._d._yoldas) or Y._d._yoldas.bitti, 15.0)
		_bak(asama + " yol gösteren durakta", _yer2(kim.global_position, d["yer"]) < 4.0, [_yer2(kim.global_position, d["yer"]), "yolda en uzak", en_uzak])
	pl.face((d["yer"] as Vector3) + Vector3(0, 0.6, 0) if kim == null else kim.global_position + Vector3(0, 1.5, 0))
	await _bek(0.4)
	await _cek("c_durak")
	pl.face((d["yer"] as Vector3) + Vector3(0, 0.3, 0))
	var n := await _uyu(m, "d", hedef)
	pl = n.player
	sozler.clear()
	_bak(asama + " bölüm başladı: ilk söz", await _kadar(func() -> bool: return not sozler.is_empty(), 40.0), [sozler.slice(0, 2), pl.global_position, Y.evre()])
	yarim = false
	await _bek(1.5)
	await _cek("e_basladi")


static func _boy(iz: PackedVector2Array) -> float:
	var b := 0.0
	for i in range(1, iz.size()):
		b += iz[i].distance_to(iz[i - 1])
	return b


## 9 → 10z (Kadri) ya da 10b (Urban): teklif kabul edildi, aynı ordugâhta ateş başında vakit geçer, işin başına yürür
func _dokuz(sonuc: String, hedef: String) -> void:
	onek = asama + "_"
	GameState.chapter_outcomes[6] = "6a.1" if sonuc == "9.1" else "6a.3"
	var m := await _baslat("chapter9", "yol_p8_9.gd")
	var pl: Player = m.player
	await _kadar(func() -> bool: return m.hud._fade.color.a < 0.01, 30.0)
	await _bek(2.0)
	perde = 0.0
	if not GameState.has_item("chickpeas"):      # Tolga'nın kesesi yanında: tezgâhta leblebi de olur
		GameState.bag.append("chickpeas")
	m.bitir(sonuc)
	await _bek(2.2)
	_bak(asama + " 9 bitti, kararmadı, serbest", not pl.frozen and Y.evre() == 1 and perde < 0.05, [Y.evre(), perde, m.hud._objective.text])
	perde = -1.0
	await _cek("a_kabul")
	var s: Dictionary = Y.satir()
	if s.is_empty():
		return
	await _kese_dene(m, pl)
	var oturak: Vector3 = s["cikis"]["yer"]
	await _yuru(pl, oturak, 0.9, 40.0, func() -> bool: return pl.zone_focus == Y.ODAK)
	pl.face((s["durak"]["yer"] as Vector3) + Vector3(0, 0.6, 0))
	await _cek("b_ates")
	var n := await _uyu(m, "c_ates", hedef)
	pl = n.player
	_bak(asama + " ateş başında kalktı", Y.evre() == 3 and not pl.frozen and pl.global_position.distance_to(oturak) < 2.0, [Y.evre(), pl.global_position, n.hud._objective.text])
	_bak(asama + " aynı ordugâh taşındı", n.day != null and n.day.gece == false and n.day.find_children("ErzakKagnisi*", "", false, false).size() == 1, n.day)
	perde = 0.0
	sozler.clear()
	await _bek(1.2)
	await _cek("d_kalkti")
	await _yuru(pl, s["varis"]["yer"], 0.8, 60.0, func() -> bool: return Y.evre() == 0)
	_bak(asama + " işin başına vardı", Y.evre() == 0, pl.global_position)
	await _bek(1.0)
	await _cek("e_varis")
	_bak(asama + " bölüm başladı: ilk söz ve hedef", await _kadar(func() -> bool: return not sozler.is_empty() and n.hud._objective.text != "", 30.0), [sozler.slice(0, 2), n.hud._objective.text])
	_bak(asama + " yolda ve varışta kararma yok", perde < 0.05, perde)
	await _bek(4.0)
	await _cek("f_basladi")
	perde = -1.0


## Kesedeki akçeyle Kadri'nin tezgâhında çorba ve leblebi: fiyat kadar düşer, yetmeyince satış olmaz
func _kese_dene(m: Node, pl: Player) -> void:
	var kt := m.find_child("KeseTezgah", true, false) as Node3D
	_bak(asama + " kese tezgâhı kuruldu", kt != null, "")
	if kt == null:
		return
	GameState.flags["kese"] = 7
	await _yuru(pl, kt.global_position + Vector3(-0.1, 0, 1.25), 0.35, 20.0)
	for t: Array in [["corba", -0.2, 5], ["leblebi", 0.2, 2], ["leblebi", 0.2, 2]]:
		var c: Dictionary = GameState.flags.get("charges", {})
		c["chickpeas"] = 2
		GameState.flags["charges"] = c
		pl.face(kt.to_global(Vector3(t[1], 0.72, 0)))
		await _kadar(func() -> bool: return pl.focus_id == "kese:" + String(t[0]), 3.0)
		await _bek(0.4)
		var yazi: String = m.hud.prompt_text()
		await _cek("k_%s_%d" % [t[0], int(t[2])])
		await _tus("interact")
		for i in (7 if t[0] == "corba" else 1):
			await _bek(0.45)
			await _cek("k_%s_al%d" % [t[0], i])
		_bak("%s kese: %s" % [asama, t[0]], int(GameState.flags["kese"]) == int(t[2]) and yazi != "", [yazi, GameState.flags["kese"], GameState.charge("chickpeas")])
		await _bek(2.5)


func _bin(pl: Player, at: Node3D, on: String) -> void:
	await _yuru(pl, at.yer(), 0.9, 60.0, func() -> bool: return pl.focus_id.begins_with("binek:"))
	pl.face(at.yer() + Vector3(0, 1.2, 0))
	await _kadar(func() -> bool: return pl.focus_id.begins_with("binek:"), 3.0)
	await _bek(0.3)
	var yazi: String = _sc().hud.prompt_text()
	await _tus("interact")
	_bak(on + " ata bindi", await _kadar(func() -> bool: return at.binili(), 8.0), [yazi, pl.focus_id, at.yer().distance_to(pl.global_position)])
	await _bek(1.5)


## Yolun ekseni boyunca atın göğsü kadar bir kutu yürütülür: yolun ortasında duran her katı şey yazılır (kişi ve hayvan sayılmaz)
func _yol_acik(y: Node3D, z0: float, z1: float, on: String) -> void:
	var uz := y.get_world_3d().direct_space_state
	var k := BoxShape3D.new()
	k.size = Vector3(1.0, 0.9, 1.0)
	var var_: Dictionary = {}
	var bosluk: Array = []
	var z := z0
	while z < z1:
		var x: float = y.eksen_x(z)
		var ust: Vector3 = y.dunya(Vector3(x, y.y_al(x, z), z))
		if uz.intersect_ray(PhysicsRayQueryParameters3D.create(ust + Vector3(0, 1.2, 0), ust - Vector3(0, 1.2, 0), 1)).is_empty():
			bosluk.append(snappedf(z, 0.5))
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = k
		q.collision_mask = 1
		q.transform = Transform3D(Basis.IDENTITY, y.dunya(Vector3(x, y.y_al(x, z) + 1.15, z)))
		for h: Dictionary in uz.intersect_shape(q, 8):
			var c := h["collider"] as Node
			if c == null or c is CharacterBody3D or c.is_in_group("binek") or str(_sc().get_path_to(c)).contains("Person"):
				continue
			var ad := str(_sc().get_path_to(c)).right(70)
			if not var_.has(ad):
				var_[ad] = [snappedf(z, 0.5), snappedf(z, 0.5)]
			var_[ad][1] = snappedf(z, 0.5)
		z += 0.5
	_bak(on + " yol baştan sona boş", var_.is_empty(), var_)
	_bak(on + " yolun altı baştan sona katı", bosluk.is_empty(), [bosluk.size(), bosluk.slice(0, 5)])


## Atın durduğu yerde önü: yarım metrede bir zemin yüksekliği ve göğüs hizasında neye çarptığı
func _on_kesit(at: Node3D) -> void:
	var f: Vector3 = at.call("_on")
	var uz := (at as CharacterBody3D).get_world_3d().direct_space_state
	var kesit: Array = []
	for i in 10:
		var q: Vector3 = at.yer() + f * (i * 0.5)
		var h := uz.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 3.0, 0), q - Vector3(0, 4.0, 0), 1, [at.get_rid(), at._kati.get_rid(), at.oyuncu.get_rid()]))
		kesit.append([snappedf(h["position"].y - at.yer().y, 0.01), str(h["collider"].get_parent().name).left(18)] if not h.is_empty() else "boş")
	_yaz("   önünde zemin", kesit)
	for yk: float in [0.5, 0.9, 1.4]:
		for yan: float in [-0.4, 0.0, 0.4]:
			var b: Vector3 = at.yer() + Vector3(0, yk, 0) + f.cross(Vector3.UP) * yan
			var h := uz.intersect_ray(PhysicsRayQueryParameters3D.create(b, b + f * 4.0, 1, [at.get_rid(), at._kati.get_rid(), at.oyuncu.get_rid()]))
			if not h.is_empty():
				_yaz("   çarpan", [yk, yan, snappedf(b.distance_to(h["position"]), 0.01), str(_sc().get_path_to(h["collider"])).right(90), h["normal"].snappedf(0.01)])


## Yolun ekseni boyunca, W ve A/D ile; düzlükte Shift
## iz: altın izin noktaları (dünya x, z); verilirse at eksenin yerine onu izler, oyuncu gibi
func _sur(y: Node3D, at: Node3D, z0: float, z1: float, on: String, bitti := Callable(), iz := PackedVector2Array()) -> void:
	var t := Time.get_ticks_msec()
	var durdu: Array = []
	var dinle := func(neden: String) -> void: durdu.append([neden, at.yer()])
	at.durdu.connect(dinle)
	var hizli := 0.0
	var son_yer: Vector3 = at.yer()
	var son_t := t
	var ok := false
	while Time.get_ticks_msec() - t < 240000 and at.binili():
		var p: Vector3 = y.global_transform.affine_inverse() * at.yer()
		if p.z >= z1 or (bitti.is_valid() and bitti.call()):
			ok = true
			break
		var z := minf(maxf(p.z, z0) + 11.0, z1 + 4.0)
		var d: Vector3 = y.dunya(Vector3(y.eksen_x(z), 0, z)) - at.yer()
		if iz.size() > 1:
			var q := _iz_ileri(iz, Vector2(p.x, p.z), 9.0)
			d = y.dunya(Vector3(q.x, 0, q.y)) - at.yer()
		d.y = 0
		var f: Vector3 = at.call("_on")
		var a := atan2(f.cross(d).y, f.dot(d))
		Input.action_press("move_forward")
		for k: Array in [["move_left", a > 0.09], ["move_right", a < -0.09], ["sprint", absf(a) < 0.4 and z1 - p.z > 30.0]]:
			if k[1]:
				Input.action_press(k[0])
			else:
				Input.action_release(k[0])
		hizli = maxf(hizli, at.hiz())
		if Time.get_ticks_msec() - son_t > 6000:
			if at.yer().distance_to(son_yer) < 2.0:
				_yaz(on + " AT TAKILDI", [at.yer(), "eksenden", p.x - y.eksen_x(p.z), "z", p.z, "neden", durdu.slice(-3)])
				_on_kesit(at)
			son_yer = at.yer()
			son_t = Time.get_ticks_msec()
		await get_tree().physics_frame
	for k: String in ["move_forward", "move_left", "move_right", "sprint"]:
		Input.action_release(k)
	at.durdu.disconnect(dinle)
	_kare_yaz(on + " sürüş")
	_bak(on + " atla vardı (%.0f sn, en hızlı %.1f m/sn)" % [(Time.get_ticks_msec() - t) / 1000.0, hizli], ok or not at.binili(), ["durdu", durdu.slice(0, 8), at.yer()])


## Altın izi yaya izler: bulunduğu yerden sonraki her köşeye yürür
func _izle(pl: Player, y: Node3D, iz: PackedVector2Array, bitti: Callable) -> void:
	var t := Time.get_ticks_msec()
	while not bitti.call() and Time.get_ticks_msec() - t < 90000:
		var p: Vector3 = y.global_transform.affine_inverse() * pl.global_position
		var q := _iz_ileri(iz, Vector2(p.x, p.z), 2.6)
		var h: Vector3 = y.dunya(Vector3(q.x, 0, q.y))
		await _yuru(pl, h, 0.9, 5.0, bitti)
		if Vector2(p.x, p.z).distance_to(iz[iz.size() - 1]) < 1.2:
			break


## İzin üstünde, p'ye en yakın yerden "ileri" metre ötedeki nokta
func _iz_ileri(iz: PackedVector2Array, p: Vector2, ileri: float) -> Vector2:
	var en := INF
	var k := 0
	var c := iz[0]
	for i in iz.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, iz[i], iz[i + 1])
		if q.distance_squared_to(p) < en:
			en = q.distance_squared_to(p)
			k = i
			c = q
	for i in range(k + 1, iz.size()):
		var u := c.distance_to(iz[i])
		if u >= ileri:
			return c.move_toward(iz[i], ileri)
		ileri -= u
		c = iz[i]
	return c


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
