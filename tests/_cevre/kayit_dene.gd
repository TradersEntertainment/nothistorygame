extends Node
## Kayıt denemesi (kapak.sh 8y içinden, geçici kullanıcı klasöründe):
##   ET=kayit SURE=700 bash kapak.sh 8y --bekle=6 --adet=0 --kodbekle=650 --kod='var t = load("res://tests/_cevre/kayit_dene.gd").new()|ch.get_tree().root.add_child(t)|t.kos(ch)'
## Akış şemasından çıkış → sıradaki bölüm kaydı → "Devam Et"; eski bölüme dönmeden önceki oyunun kopyası; hedef kutusu;
## Sonsuz Kuşatma'nın bitiş kartı. Satırlar "KAYIT ok|HATA …", sonda KAYITDENE PASS/FAIL.
## Arenanın yalnızı: aynı komuta --kisim=2 eklenir. Görüntüsüz, bölüm yüklemeden (yalnız şema, tuşlar ve kayıt dosyası):
##   bash bassiz.sh res://tests/_cevre/kayit_dene.tscn

var iyi := true
var dizin := "C:/oyun/kare/kapak/"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if get_tree().current_scene == self:
		_hafif()


## Bölüm yüklemeden: şemada Q ve pencereyi kapatma, sıradaki bölüm kaydı, ondan devam, geri dönüş kopyası, eski biçim kayıt
func _hafif() -> void:
	if not _temizle():
		return
	var hud := Hud.new()
	add_child(hud)
	await get_tree().process_frame
	GameState.reset_run()
	for n in range(2, 10):
		GameState.current_chapter = n
		GameState._snapshots[n] = {"flags": {"iz": n, "o": 0.1234567890123 * n}, "telsiz_bag": 3, "paradox": n,
			"bag": ["phone"] as Array[String], "outcomes": {n - 1: "%d.1" % (n - 1)}, "scene": "res://scenes/chapter%d.tscn" % n}
	GameState._write(GameState.AUTO_PATH, GameState.run_data())
	GameState.flags["iz"] = 99
	GameState.bag.assign(["cube", "phone"])
	GameState.set_outcome(9, "9.2")
	for yol: String in ["q", "pencere"]:
		var sonuc := [""]
		var dinle := func() -> void: sonuc[0] = await hud.show_flowchart(Flowchart.new(), true)
		dinle.call()
		await _olana(func() -> bool: return GameState.sema_bekliyor)
		await _bekle(1.2)
		_bak(yol + ": şema bekliyor", sonuc[0] == "" and not get_tree().auto_accept_quit)
		if yol == "q":
			await _q_bas(sonuc)
		else:
			GameState.notification(NOTIFICATION_WM_CLOSE_REQUEST)
		await _olana(func() -> bool: return sonuc[0] != "")
		_bak(yol + ": bölümün next dalına gider", sonuc[0] == "next" and GameState.cikista_kaydet == "cik", sonuc[0])
		GameState.cikista_kaydet = ""
		GameState.sema_ac(false)
	var r2 := [""]
	var dinle2 := func() -> void: r2[0] = await hud.show_flowchart(Flowchart.new(), false)
	dinle2.call()
	await _bekle(1.5)
	await _tusla(KEY_Q)
	await _olana(func() -> bool: return r2[0] != "")
	_bak("sıradaki bölümü olmayan sonda Q eskisi gibi", r2[0] == "quit" and GameState.cikista_kaydet == "" and not GameState.sema_bekliyor, r2[0])
	GameState._sonraki_yaz("res://scenes/chapter10b.tscn")
	var d := GameState.read_auto()
	_bak("sıradaki bölüm dosyada", int(d["chapter"]) == 9 and String(d["sonraki"]["path"]).ends_with("chapter10b.tscn") and int(d["sonraki"]["chapter"]) == 10)
	var acilan := GameState.prepare_load(GameState.read_auto())
	_bak("devam: o anki durum", acilan.ends_with("chapter10b.tscn") and GameState.flags["iz"] == 99 and GameState.bag == (["cube", "phone"] as Array[String])
		and GameState.chapter_outcomes[9] == "9.2" and GameState.current_chapter == 9, acilan)
	GameState._onceki_yedekle({"snapshots": GameState._snapshots, "sonraki": d["sonraki"]})
	_bak("devamda kopya yok", GameState.read_slot(4).is_empty())
	acilan = GameState.prepare_load(d, 4)
	GameState._onceki_yedekle({"snapshots": GameState._snapshots, "sonraki": {}})
	var y := GameState.read_slot(4)
	_bak("4'e dönmeden önce tam kopya", acilan.ends_with("chapter4.tscn") and int(y.get("chapter", 0)) == 9 and y.has("sonraki") and GameState._snapshots.size() == 3)
	# Eski sürümün kaydı: "sonraki" alanı yok
	var eski := d.duplicate(true)
	eski.erase("sonraki")
	acilan = GameState.prepare_load(eski)
	_bak("eski biçim kayıt açılıyor", acilan.ends_with("chapter9.tscn") and GameState.current_chapter == 9)
	_hedef()
	await _sehir_devri()
	await _sema_menusu(hud)
	_bitir()


## Şemada Esc: menü açılmadan sıradaki bölüm kayda girer; yuvaya kaydetmek ve eski bölüme dönmek biten bölümü kaybettirmez.
## Bölümün yerine onun "next" dalını yapan küçük bir işlev bekler (yan etkisiyle: bir kez çalışmalı).
func _sema_menusu(hud: Hud) -> void:
	const SIRADAKI := "res://scenes/chapter10b.tscn"
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("save_"):
			DirAccess.remove_absolute("user://" + f)
	GameState.reset_run()
	for n in range(2, 10):
		GameState._snapshots[n] = {"flags": {"iz": n}, "telsiz_bag": 3, "paradox": n, "bag": ["phone"] as Array[String],
			"outcomes": {n - 1: "%d.1" % (n - 1)}, "scene": "res://scenes/chapter%d.tscn" % n}
	GameState.current_chapter = 9
	GameState._write(GameState.AUTO_PATH, GameState.run_data())
	GameState.flags["iz"] = 99
	GameState.set_outcome(9, "9.2")
	var say := [0]
	var sema := Flowchart.new()
	var bolum := func() -> void:
		var r: String = await hud.show_flowchart(sema, true)
		if r == "next":
			say[0] += 1
			GameState.flags["dal"] = say[0]
			GameState.change_scene(SIRADAKI)
	bolum.call()
	await _bekle(1.5)
	await _tusla(KEY_ESCAPE)
	await _olana(func() -> bool: return hud._menu != null)
	var oto := GameState.read_auto()
	_bak("şemada Esc: menü açık, şema yerinde, sahne değişmedi", hud._menu != null and get_tree().paused and is_instance_valid(sema)
		and sema.is_inside_tree() and not sema.is_queued_for_deletion() and GameState.sema_bekliyor and not GameState.changing)
	_bak("şemada Esc: sıradaki bölüm otomatik kayıtta", String(oto.get("sonraki", {}).get("path", "")) == SIRADAKI and oto["sonraki"]["outcomes"].get(9, "") == "9.2")
	if hud._menu == null:
		return
	hud._menu.show_slots(true)
	await _bekle(0.3)
	_dugme(hud._menu, tr("UI_MENU_SLOT") % 1).pressed.emit()
	var yuva := GameState.read_slot(1)
	_bak("şemada Kaydet: yuvada sıradaki bölüm", String(yuva.get("sonraki", {}).get("path", "")) == SIRADAKI
		and yuva["sonraki"]["outcomes"].get(9, "") == "9.2" and int(yuva["sonraki"]["flags"].get("iz", 0)) == 99)
	await _bekle(0.5)
	_bak("kaydettikten sonra sayfa ekrana sığıyor", hud._menu._panel.get_global_rect().end.y <= hud.get_viewport().get_visible_rect().size.y,
		[hud._menu._panel.get_global_rect(), hud.get_viewport().get_visible_rect().size])
	hud._menu.picked.emit("resume", 0)
	await _bekle(0.5)
	_bak("Devam: şema sürüyor", hud._menu == null and not get_tree().paused and GameState.sema_bekliyor and sema.is_inside_tree())
	await _tusla(KEY_ESCAPE)
	await _olana(func() -> bool: return hud._menu != null)
	_bak("ikinci Esc bölümün dalını yeniden çalıştırmaz", hud._menu != null and say[0] == 1, say[0])
	GameState._pt_survey_busy = true      # sahne değişmesin, yalnız kayıt işi görülsün
	hud._menu.picked.emit("chapter", 4)
	await _bekle(0.3)
	var kopya := GameState.read_slot(GameState.SLOTS + 1)
	_bak("4'e dönünce ↺ kopyasında biten bölüm de var", int(kopya.get("chapter", 0)) == 9 and String(kopya.get("sonraki", {}).get("path", "")) == SIRADAKI
		and GameState._snapshots.size() == 3)
	var acilan := GameState.prepare_load(kopya)
	_bak("↺ sıradaki bölümü o anki durumla açar", acilan == SIRADAKI and GameState.chapter_outcomes.get(9, "") == "9.2" and GameState.flags["iz"] == 99, acilan)
	acilan = GameState.prepare_load(yuva)
	_bak("yuva da öyle", acilan == SIRADAKI and GameState.chapter_outcomes.get(9, "") == "9.2" and GameState.flags["iz"] == 99, acilan)
	GameState._pt_survey_busy = false
	# Deneme koşusu otomatik kayda yazmaz ama yuvaya biten bölümle kaydedilir
	GameState.deneme_kosusu = true
	GameState._sonraki = {}
	GameState._write(GameState.AUTO_PATH, {"snapshots": {}, "chapter": 1})
	GameState._sonraki_yaz(SIRADAKI)
	GameState.save_slot(2)
	_bak("deneme koşusu: otomatik kayda dokunmaz, yuvada sıradaki bölüm var", not GameState.read_auto().has("sonraki") and GameState.read_slot(2).has("sonraki"))
	GameState.deneme_kosusu = false
	# Bölüm gerçekten yüklenmesin (görüntüsüz koşuda dakikalar sürer): geçiş kapısı yolu alıp "ben götürüyorum" der
	var kapi := GDScript.new()
	kapi.source_code = "static var istenen := []\nstatic func basla(_s, p) -> bool:\n\tistenen.append(p)\n\treturn true\nstatic func durum() -> Dictionary:\n\treturn {}\n"
	kapi.reload()
	var asil := GameState.yol_gd()
	GameState._yol_betik = kapi
	for i in 12:
		if not GameState.sema_bekliyor:
			break
		await _tusla(KEY_ENTER)
		await _bekle(0.5)
	GameState._yol_betik = asil
	_bak("Enter: sıradaki bölüme bir kez geçti", kapi.get("istenen") == [SIRADAKI] and say[0] == 1 and not is_instance_valid(sema), kapi.get("istenen"))


## 23'ün şehri yalnız 24'e giderken emanete girer (şemadan ana menüye ya da başka bölüme gidilirse bölümle silinir)
func _sehir_devri() -> void:
	var emanet: GDScript = load("res://scripts/acikdunya/emanet.gd")
	var bos := Node3D.new()
	get_tree().root.add_child(bos)
	get_tree().current_scene = bos      # bundan sonra sahne değişse de deneme yaşar
	var sehir := Node3D.new()
	sehir.add_to_group("emanet")
	sehir.set_meta("emanet", "v2")
	bos.add_child(sehir)
	var b := IstBaglama.new()
	bos.add_child(b)
	b.set_process(false)
	var perde := LoadingScreen.new("res://scenes/chapter24.tscn")
	GameState._loader = perde
	for hedef: String in ["chapter1", "chapter4", "chapter24"]:
		GameState.changing = true
		GameState.gidilen_sahne = "res://scenes/%s.tscn" % hedef
		b._devret_yol = "res://scenes/chapter24.tscn"
		b._process(0.0)
		await get_tree().process_frame
		await get_tree().process_frame
		_bak("şehir devri: hedef " + hedef, emanet.call("var_mi", "v2") == (hedef == "chapter24") and b._devret_yol == "")
	emanet.call("birak")
	GameState._loader = null
	GameState.changing = false
	perde.free()
	b.queue_free()


## Vaka Dosyası hedefinin adımı: karar verilince bir sonraki bölümde söylenmez, o bölüme (ya da öncesine) dönülünce yine söylenir
func _hedef() -> void:
	GameState.review_goal = {"final": "big_bang", "step": "Bölüm 9 · Teklifler", "ch": 9}
	var hedef := GameState.review_goal
	GameState.snapshot(9)
	_bak("hedef: bölümün başında adım var", GameState.hedef_adimi() == "Bölüm 9 · Teklifler")
	GameState.set_outcome(9, "9.3")
	GameState.snapshot(9)      # akış şemasındaki "Bölümü yeniden oyna"
	_bak("hedef: yeniden oynayınca adım var", GameState.hedef_adimi() == "Bölüm 9 · Teklifler")
	GameState.set_outcome(9, "9.3")
	GameState.snapshot(10)
	_bak("hedef: 10'da yalnız final", GameState.hedef_adimi() == "" and GameState.review_goal["final"] == "big_bang")
	for ch: int in [9, 5]:      # Bölümler'den dönüş: rewind_to'nun durum kısmı
		GameState.prepare_load(GameState.run_data(), ch)
		GameState.review_goal = hedef
		GameState.snapshot(ch)
		_bak("hedef: %d'e dönünce adım var" % ch, GameState.hedef_adimi() == "Bölüm 9 · Teklifler")
	GameState.review_goal = {"final": "big_bang", "step": "Kuşatma", "ch": 24}
	GameState.current_chapter = Siege.BUREAU
	_bak("hedef: Büro önsözü kuşatma adımından önce", GameState.hedef_adimi() == "Kuşatma")
	GameState.current_chapter = 13
	_bak("hedef: 13 kuşatma adımından sonra", GameState.hedef_adimi() == "")
	GameState.review_goal = {}


## Q: şema ilk 0,4 sn tuş okumaz, yüklü bilgisayarda bu süre uzar; sonuç gelene dek yeniden basılır
func _q_bas(sonuc: Array) -> void:
	for i in 12:
		await _tusla(KEY_Q)
		if sonuc[0] != "":
			return
		await _bekle(0.8)


func _temizle() -> bool:
	var yer := ProjectSettings.globalize_path("user://").replace("\\", "/")
	if not ("oyun_gecici" in yer or "oyun/gecici/appdata" in yer):      # yalnız sınama klasörleri: sahibinin kaydına dokunulmaz
		print("KAYIT HATA geçici kullanıcı klasörü değil, durdu")
		get_tree().quit(1)
		return false
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("save_"):
			DirAccess.remove_absolute("user://" + f)
	return true


func _bak(ad: String, kosul: bool, ek: Variant = "") -> void:
	print("KAYIT %s %s %s" % ["ok" if kosul else "HATA", ad, ek])
	iyi = iyi and kosul


func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn, true, false, true).timeout


func _sahne(ad: String, sn := 150.0) -> Node:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < sn * 1000.0:
		var sc := get_tree().current_scene
		if sc != null and sc.scene_file_path.get_file() == ad + ".tscn" and sc.is_node_ready() and not GameState.changing:
			await _bekle(2.5)
			return get_tree().current_scene
		await get_tree().process_frame
	print("KAYIT HATA sahne açılmadı: ", ad)
	iyi = false
	return null


func _cek(ad: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dizin + "kayit_%s.jpg" % ad, 0.92)


## Gerçek girdi olayı: Input.action_press zamanlayıcıdan gelince is_action_just_pressed'i bir kare kaçırıyor
func _tusla(kod: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = kod
	e.physical_keycode = kod
	await _tus(e)


## Koşul tutana kadar (yüklü bilgisayarda kareler seyrek)
func _olana(kosul: Callable, sn := 12.0) -> bool:
	var t := Time.get_ticks_msec()
	while not kosul.call():
		if Time.get_ticks_msec() - t > sn * 1000.0:
			return false
		await get_tree().process_frame
	return true


func _tus(e: InputEvent) -> void:
	e.set("pressed", true)
	Input.parse_input_event(e)
	await _bekle(0.15)
	var b: InputEvent = e.duplicate()
	b.set("pressed", false)
	Input.parse_input_event(b)
	await _bekle(0.3)


func _dugme(m: Node, yazi: String) -> Button:
	for b: Button in m.find_children("*", "Button", true, false):
		if b.text.begins_with(yazi):
			return b
	return null


func kos(ch: Node) -> void:
	if not _temizle():
		return
	# 8y'yi asıl sahne yap: müzik ve ortam sesi tablodan seçilsin
	get_tree().current_scene = ch
	await _bekle(0.5)
	if "--kisim=2" in OS.get_cmdline_user_args():
		var sn := [""]
		var dn := func() -> void: sn[0] = await ch.hud.show_flowchart(ch._make_chart(), true)
		dn.call()
		await _olana(func() -> bool: return GameState.sema_bekliyor, 40.0)
		await _bekle(1.0)
		await _cek("sema")
		await _q_bas(sn)
		_bak("Q: bölümün next dalına gider", sn[0] == "next" and GameState.cikista_kaydet == "cik", sn[0])
		GameState.cikista_kaydet = ""
		GameState.sema_ac(false)
		await _kusatma()
		return
	_bak("8y müzik/ortam/adım (sahne dosyasından)", Audio.current_music() == "tension" and Audio._ambience_name == "amb_wall_day" and Audio.step_surface == "grass")
	ch.phase = "done"
	# Uzunca bir oyun: 2-8 bölüm başları
	GameState._snapshots.clear()
	for n in range(2, 9):
		GameState._snapshots[n] = {"flags": {"iz": n, "ondalik": 0.1234567890123 * n}, "telsiz_bag": 3, "paradox": n, "bag": ["phone", "tape"] as Array[String],
			"outcomes": {n - 1: "%d.1" % (n - 1)}, "scene": "res://scenes/chapter%d.tscn" % n}
	GameState.chapter_outcomes[6] = "6b.1"
	GameState.bag.assign(["phone", "cube"])
	GameState._snapshots.erase(80)
	GameState.snapshot(80)
	await _bekle(0.3)
	var once := GameState.read_auto()
	_bak("oto kayıt bölüm başında", int(once.get("chapter", 0)) == 80 and not once.has("sonraki"))
	# Bölüm biter, akış şeması: Esc → menü → Ana menü
	GameState.flags["deneme_izi"] = 7
	ch._outcome = "8Y.1"
	ch._end_chapter()
	await _olana(func() -> bool: return GameState.sema_bekliyor, 60.0)
	await _bekle(1.0)
	_bak("şema bekliyor", GameState.sema_bekliyor and not get_tree().auto_accept_quit)
	var k := InputEventKey.new()
	k.keycode = KEY_ESCAPE
	k.physical_keycode = KEY_ESCAPE
	await _tus(k)
	await _olana(func() -> bool: return ch.hud._menu != null)
	_bak("şemada menü açıldı", ch.hud._menu != null)
	if ch.hud._menu != null:
		_dugme(ch.hud._menu, tr("UI_MENU_MAIN")).pressed.emit()
	await _olana(func() -> bool: return GameState.changing, 40.0)
	var d := GameState.read_auto()
	var s: Dictionary = d.get("sonraki", {})
	_bak("sıradaki bölüm kaydı", String(s.get("path", "")) == "res://scenes/chapter9.tscn" and s.get("flags", {}).get("deneme_izi", 0) == 7
		and s.get("outcomes", {}).get(80, "") == "8Y.1", [s.get("path"), s.get("chapter"), s.get("bag")])
	_bak("pencere kapatma eski hâline döndü", get_tree().auto_accept_quit and not GameState.sema_bekliyor and GameState.cikista_kaydet == "")
	# Başlık ekranı → ana menü → Devam Et
	var g := await _sahne("chapter1")
	GameState.review_goal = {"final": "big_bang", "step": "x", "ch": 9}
	for i in 60:
		if g.hud._menu != null:
			break
		if g.hud._title_active:
			await _tusla(KEY_SPACE)
		await _bekle(0.4)
	_bak("ana menü açıldı", g.hud._menu != null)
	await _bekle(1.2)
	await _cek("anamenu")
	var dv := _dugme(g.hud._menu, tr("UI_MENU_CONTINUE"))
	_bak("Devam Et sıradaki bölümü yazıyor", dv != null and dv.text.ends_with(GameMenu.chapter_title(9, "res://scenes/chapter9.tscn")), dv.text if dv else "")
	dv.pressed.emit()
	g = await _sahne("chapter9")
	_bak("Devam Et 9'u o anki durumla açtı", GameState.flags.get("deneme_izi", 0) == 7 and GameState.chapter_outcomes.get(80, "") == "8Y.1"
		and GameState._snapshots.has(80) and GameState._snapshots.has(9) and GameState.current_chapter == 9, GameState._snapshots.keys())
	d = GameState.read_auto()
	_bak("9'un kendi kaydı", int(d["chapter"]) == 9 and not d.has("sonraki"))
	_bak("kopya gereksiz, yazılmadı", GameState.read_slot(4).is_empty())
	_bak("başka kayıt eski hedefi sildi", GameState.review_goal.is_empty())
	# Şemada Q
	var c2 := Flowchart.new()
	var sonuc := [""]
	var dinle := func() -> void: sonuc[0] = await g.hud.show_flowchart(c2, true)
	dinle.call()
	await _olana(func() -> bool: return GameState.sema_bekliyor, 40.0)
	await _bekle(1.5)
	await _tusla(KEY_Q)
	await _olana(func() -> bool: return sonuc[0] != "", 20.0)
	_bak("Q: next ve kayıt isteği", sonuc[0] == "next" and GameState.cikista_kaydet == "cik", sonuc[0])
	GameState.cikista_kaydet = ""
	GameState.sema_ac(false)
	# Eski bölüme dönüş: 9 → 3; hedef kalır, tam oyunun kopyası yazılır
	GameState.review_goal = {"final": "big_bang", "step": "Bölüm 9", "ch": 9}
	GameState.rewind_to(3)
	_bak("geri dönüş hedefi korudu", GameState.review_goal.get("final", "") == "big_bang")
	g = await _sahne("chapter3")
	d = GameState.read_auto()
	var y := GameState.read_slot(4)
	_bak("oto kayıt 3'te", int(d["chapter"]) == 3 and not (d["snapshots"] as Dictionary).has(9))
	_bak("tam oyunun kopyası", not y.is_empty() and int(y["chapter"]) == 9 and (y["snapshots"] as Dictionary).size() == 9, y.get("snapshots", {}).keys())
	# Aynı bölümün başına dönmek kopya yazmaz; kısa dal uzun oyunun kopyasını ezmez
	GameState._onceki_yedekle({"snapshots": GameState._snapshots})
	_bak("kaybolan yoksa kopya yok", GameState.read_slot(5).is_empty())
	GameState._onceki_yedekle({"snapshots": {}})
	_bak("saklı oyunun parçası yeniden yazılmaz", GameState.read_slot(5).is_empty())
	var kisa := d.duplicate(true)
	for i in 5:
		kisa["snapshots"][3]["paradox"] = 50 + i
		GameState._write(GameState.AUTO_PATH, kisa)
		GameState._onceki_yedekle({"snapshots": {}})
	_bak("uzun oyun üç küçük kopyayla silinmedi", int(GameState.read_slot(4)["chapter"]) == 9 and not GameState.read_slot(6).is_empty())
	GameState._write(GameState.AUTO_PATH, d)
	# Duraklatma: Çıkış onayı ve Yükle sayfası
	g.hud._set_paused(true)
	await _bekle(0.5)
	_dugme(g.hud._menu, tr("UI_MENU_QUIT")).pressed.emit()
	await _bekle(0.4)
	await _cek("cikis_onay")
	g.hud._menu.show_slots(false)
	await _bekle(0.4)
	await _cek("yukle")
	g.hud._menu.show_slots(true)
	await _bekle(0.3)
	_bak("Kaydet sayfasında kopya satırı yok", _dugme(g.hud._menu, "↺") == null)
	g.hud._menu.picked.emit("resume", 0)
	await _bekle(0.3)
	var yol := GameState.prepare_load(GameState.read_slot(4))
	_bak("kopya 9'u açar", yol == "res://scenes/chapter9.tscn" and GameState.current_chapter == 9, yol)
	GameState.prepare_load(d)
	# Hedef kutusu: karar verilince yalnız final
	GameState.review_goal = {"final": "big_bang", "step": "Bölüm 9 · Teklifler", "ch": 9}
	GameState.set_outcome(9, "9.2")
	GameState.current_chapter = 10
	g.hud._show_review_goal()
	var kutu: Label = null
	for l: Label in g.hud.find_children("*", "Label", true, false):
		if l.text == (tr("UI_RV_GOAL") % [tr("UI_CH15_FINAL_BIG_BANG"), ""]).rstrip(" ·"):
			kutu = l
	_bak("hedef kutusunda yalnız final", kutu != null, kutu.text if kutu else "")
	await _kusatma()


func _bitir() -> void:
	print("KAYITDENE %s" % ("PASS" if iyi else "FAIL"))
	get_tree().quit(0 if iyi else 1)


func _kusatma() -> void:
	GameState.flags["arena_side"] = "O"
	GameState.change_scene("res://scenes/arena.tscn")
	var g := await _sahne("arena")
	_bak("arena müziği", Audio.current_music() == "battle_ottoman" and Audio._ambience_name == "amb_battle_o", [Audio.current_music(), Audio._ambience_name])
	await _olana(func() -> bool: return g.duel.active, 40.0)
	await _bekle(1.0)
	g.duel.stop()
	g.duel.finished.emit(false)      # oyuncu düştü: asıl yoldan bitiş kartı
	await _olana(func() -> bool: return g.hud.menu_kapali and g.hud._card_live(), 40.0)
	await _tusla(KEY_ENTER)          # ilk saniye sayılmaz
	await _bekle(3.0)
	_bak("düşerken basılan tuş kartı geçmedi", not GameState.changing)
	await _cek("arena")
	await _tusla(KEY_SPACE)
	await _tusla(KEY_E)
	await _bekle(0.5)
	g.hud.focus_test_unfocused = true
	g.hud._focus_lost()
	await _bekle(0.8)
	_bak("tık ve odak kaybı kartı bozmadı", not GameState.changing and g.hud._menu == null and not get_tree().paused)
	var j := InputEventJoypadButton.new()
	j.button_index = JOY_BUTTON_START
	await _tus(j)
	_bak("Start ana menüye döner", GameState.changing or (get_tree().current_scene != null and get_tree().current_scene.scene_file_path == GameState.menu_yolu(GameState.BOLUM_1)), GameState.skip_title)
	_bak("ses duraklamış kalmadı", not Audio.held())
	_bitir()
