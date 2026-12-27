extends Node
## P1 ÇEKİRDEK denemesi (görüntüsüz): bash C:/oyun/arac/bassiz.sh res://tests/_cevre/yol_p1.tscn
## Küçük sahte bölümlerle (yol_sahte/) bütün hâller: tablo boş, serbest kalış, E'lerin susması, kayıt, yuva, anket, "Geri",
## dinlenme → varış, yanlış hedef, yeniden oynama. Sonuç: YOLP1 PASS/FAIL
## Görüntülü (gerçek yükleme perdesi ve örtüyle), oyun kuyruğunda: ET=yol_p1m SURE=600 bash C:/oyun/arac/kapak_once.sh 10l
##   --bekle=1 --kodbekle=9999 --kod="var n = load('res://tests/_cevre/yol_p1.gd').new()|n.surucu = true|pl.get_tree().root.add_child(n)"
const M := "res://tests/_cevre/yol_sahte/chapter24o.tscn"
const N := "res://tests/_cevre/yol_sahte/chapter43o.tscn"
var surucu := false
var sonra: Array[String] = []        # görüntülü koşuda ardından açılacak denemeler (son deneme oyunu kapatır)
var kalan := 0
var satir := {"id": "24o>43o", "m": "chapter24o", "sonuc": [], "n": "chapter43o", "n_yol": N, "bitis": [25, 5, 9.0],
	"durak": {"tur": "ates", "yer": Vector3(12, 0, 0), "r": 2.2}, "emanet": "",
	"cikis": {"yer": Vector3(12, 0, 2), "yon": 0.4}, "varis": {"yer": Vector3(21, 0, 2), "r": 3.0, "kart": "varis"},
	"icerik": [], "yazi_m": "UI_YOL_REST", "yazi_n": "UI_OBJ43O_OTAG"}
var Y: GDScript
var T: GDScript


func _ready() -> void:
	if surucu:
		process_mode = Node.PROCESS_MODE_ALWAYS
		_kos.call_deferred()
		return
	var r: Node = load("res://tests/_cevre/yol_p1.gd").new()
	r.surucu = true
	r.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child.call_deferred(r)


func _bak(ad: String, ok: bool, ek: Variant = "") -> void:
	print("  %s %s %s" % ["tamam" if ok else "KALDI", ad, ek])
	if not ok:
		kalan += 1


func _bek(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _kadar(k: Callable, en := 12.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not k.call():
		await get_tree().process_frame
		if Time.get_ticks_msec() - t0 > en * 1000.0:
			return false
	return true


func _sc() -> Node:
	return get_tree().current_scene


func _ac(yol: String) -> Node:
	Y.zorla = 0
	GameState.change_scene(yol, false)
	await _kadar(func() -> bool: return _sc() != null and _sc().scene_file_path == yol and _sc().is_node_ready() and not GameState.changing)
	Y.zorla = 1
	await _bek(0.3)
	return _sc()


func _kos() -> void:
	Y = GameState.yol_gd()
	T = load("res://scripts/acikdunya/yol_tablo.gd")
	GameState.flags["siege_side"] = "O"
	GameState.settings["yol"] = true
	if DisplayServer.get_name() == "headless":
		_bak("başsız koşuda yol kapalı", not Y.acik_mi())
	else:
		_bak("oyunda yol açık", Y.acik_mi())
		GameState.autotest = true
		_bak("bot koşusunda kapalı", not Y.acik_mi())
		GameState.autotest = false
		for e: Node in get_tree().root.get_children().filter(func(c: Node) -> bool: return String(c.scene_file_path).contains("chapter")):
			e.queue_free()
	var gercek: Array = T.satirlar()
	print("  tablodaki satırlar: ", gercek.map(func(s: Dictionary) -> String: return s["id"]))

	print("1 tablo boş: bugünkü geçiş")
	T.deneme([])
	var m := await _ac(M)
	var f0 := GameState.flags.duplicate(true)
	_bak("next_peek yan etkisiz", Siege.next_peek(24) == "res://scenes/chapter43o.tscn" and var_to_str(f0) == var_to_str(GameState.flags), Siege.next_peek(24))
	_bak("satır yok", not Y.satir_var(M, "24O.1") and not Y.basla(m, N) and Y.dugum() == null)
	m.hud.fade_to(1.0, 0.0)
	await _bek(0.3)
	_bak("kararma çalışıyor", m.hud._fade.color.a > 0.9)

	print("2 serbest kalış")
	T.deneme([satir])
	m = await _ac(M)
	await m.bitir("24O.1")
	await _bek(0.5)
	_bak("bölüm hemen bitti, sahne aynı", m.bitti and _sc() == m and not GameState.changing)
	_bak("evre M_SERBEST", Y.evre() == 1 and Y.yolda())
	_bak("ekran açık", m.hud._fade.color.a < 0.01 and not m.hud.is_faded(), m.hud._fade.color.a)
	_bak("oyuncu serbest", not m.player.frozen)
	_bak("köşe kartı var", m.hud.find_child("KoseKarti", false, false) != null)
	_bak("şema saklandı", Y.saklanan_sema() != null and Y.saklanan_sema().footer_lines.size() == 1)
	_bak("hedef dinlenme yeri", m.hud.marker.target is Vector3 and absf((m.hud.marker.target as Vector3).y - 3.4) < 0.2, m.hud.marker.target)
	var a0: int = m.adim_n
	m.player.interacted.emit("is")
	await _bek(0.3)
	_bak("M'nin E'si ve adımı uyuyor", m.e_sayisi == 0 and m.adim_n == a0, [m.e_sayisi, m.adim_n - a0])
	var d: Dictionary = GameState.run_data()
	_bak("kayıtta sonraki ve yol", d.has("sonraki") and d["sonraki"]["path"] == N and d.get("yol", {}).get("evre", "") == "m", d.get("yol", {}))
	_bak("otomatik kayıt da öyle", GameState.read_auto().has("sonraki"))
	GameState.save_slot(1)

	print("3 yolun başı, yolu geç, dinlenme, varış")
	m.player.global_position = Vector3(5, 2.05, 9)
	Y.basa_don()
	await _bek(0.6)
	_bak("yolun başına dönüldü", m.player.global_position.distance_to(Vector3(0, 2, 0)) < 0.6, m.player.global_position)
	Y.gec()
	await _kadar(func() -> bool: return m.player.focus_id == Y.ODAK, 8.0)
	_bak("durağın yanı: E odağı", m.player.focus_id == Y.ODAK, [m.player.focus_id, m.player.global_position])
	_bak("ateşin içinde değil", m.player.global_position.distance_to(Vector3(12, 2, 0)) > 1.3 and m.player.global_position.y < 2.3)
	_bak("istem yazıyor", m.hud.prompt_text() != "", m.hud.prompt_text())
	GameState.flags["kese"] = 77
	m.player.interacted.emit(m.player.focus_id)
	var ok := await _kadar(func() -> bool: return _sc() != null and _sc() != m and _sc().scene_file_path == N and Y.evre() == 3, 60.0)
	_bak("N açıldı, evre N_YOLU", ok, Y.evre())
	if not ok:
		_son()
		return
	var n := _sc()
	await _kadar(func() -> bool: return load("res://scripts/acikdunya/ortulu_gecis.gd").suren() == null, 25.0)
	await _bek(0.5)
	_bak("uyandığı yer, zeminde", n.player.global_position.distance_to(Vector3(12, 2, 2)) < 0.4, n.player.global_position)
	_bak("kart bekliyor, N uyuyor, ekran açık", not n.kart_dondu and not n.is_processing() and n.hud._fade.color.a < 0.05 and not n.player.frozen)
	_bak("yoldaki akçe geldi", int(GameState.flags.get("kese", 0)) == 77)
	var au := GameState.read_auto()
	_bak("otomatik kayıt: 43 ve yol n", int(au.get("chapter", 0)) == 43 and au.get("yol", {}).get("evre", "") == "n" and not au.has("sonraki"), au.get("yol", {}))
	print("  son yolda kazanç")
	GameState.flags["kese"] = 80
	GameState.bag.append("simit")
	GameState.bag_changed.emit("simit", "add", "")
	await _bek(0.3)
	au = GameState.read_auto()
	var sn: Dictionary = au["snapshots"][43]
	_bak("kazanç bölüm başı kaydında, yol duruyor", int(sn["flags"].get("kese", 0)) == 80 and "simit" in sn["bag"] and au.has("yol"), [sn["flags"].get("kese"), sn["bag"]])
	Y.kazanc_yaz()
	_bak("ikinci yazım iki kez eklemez", int(GameState._snapshots[43]["flags"].get("kese", 0)) == 80 and GameState._snapshots[43]["bag"].count("simit") == 1)
	n.player.global_position = Vector3(19.0, 2.05, 2.0)
	n.player.global_rotation.y = 1.0
	await _kadar(func() -> bool: return Y.evre() == 0, 3.0)
	_bak("vardı, kart hemen dönmedi", Y.evre() == 0 and not n.kart_dondu and n.player.frozen)
	_bak("canlı başlık", n.hud.find_child("YolBaslik", false, false) != null)
	await _kadar(func() -> bool: return n.kart_dondu, 4.0)
	await _bek(1.0)
	_bak("kart döndü, N uyandı", n.kart_dondu and n.is_processing())
	_bak("ışınlama geri alındı", n.player.global_position.distance_to(Vector3(19, 2, 2)) < 0.4, n.player.global_position)
	n.player.interacted.emit("x")
	_bak("N'nin E'si yanıt veriyor", n.e_sayisi == 1)
	_bak("kayıttan yol silindi", not GameState.read_auto().has("yol") and int(GameState.read_auto().get("chapter", 0)) == 43)

	print("4 yuva kaydı sıradaki bölümü açar")
	var yu: Dictionary = GameState.read_slot(1)
	_bak("yuvada sonraki", yu.has("sonraki") and yu.has("yol") and int(yu["chapter"]) == 24)
	GameState.load_run(yu)
	ok = await _kadar(func() -> bool: return _sc() != null and _sc() != n and _sc().scene_file_path == N and Y.evre() == 3, 25.0)
	n = _sc()
	await _bek(0.5)
	_bak("N açıldı, yolda uyandı", ok and n.player.global_position.distance_to(Vector3(12, 2, 2)) < 0.4 and not n.kart_dondu, n.player.global_position)
	print("  yolda 'bölümün başına dön'")
	GameState.rewind_to(43)
	ok = await _kadar(func() -> bool: return _sc() != null and _sc() != n and _sc().scene_file_path == N and _sc().kart_dondu, 15.0)
	_bak("doğrudan açıldı, yol yok", ok and Y.evre() == 0)

	print("5 eski kayıt (yol parçası yok)")
	yu.erase("yol")
	n = _sc()
	GameState.load_run(yu)
	ok = await _kadar(func() -> bool: return _sc() != null and _sc() != n and _sc().scene_file_path == N and _sc().kart_dondu, 15.0)
	_bak("bugünkü gibi başından", ok and Y.evre() == 0)

	print("6 anket açıkken")
	GameState.settings["playtest"] = true
	m = await _ac(M)
	await _bek(0.3)
	m.bitir("24O.1")
	ok = await _kadar(func() -> bool: return m.hud.get_node_or_null("PlaytestSurvey") != null, 5.0)
	_bak("anket çıktı", ok)
	_bak("anket sürerken yol daha açılmadı", Y.evre() == 0)
	if ok:
		m.hud.get_node("PlaytestSurvey").done.emit({"puan": 4})
	await _bek(0.6)
	_bak("anketten sonra yol açıldı", Y.evre() == 1 and _sc() == m and not m.player.frozen and not get_tree().paused, Y.evre())
	print("  yolda yeniden oyna")
	GameState.replay_scene()
	ok = await _kadar(func() -> bool: return _sc() != null and _sc() != m and _sc().scene_file_path == M, 15.0)
	_bak("M baştan açıldı, yol kapandı", ok and Y.evre() == 0)

	print("7 kapatma kartında Geri")
	m = await _ac(M)
	GameState.play_time += 100.0
	m.bitir("24O.1")
	await _kadar(func() -> bool: return m.hud.get_node_or_null("PlaytestSurvey") != null, 5.0)
	GameState.cikista_kaydet = "cik"          # anket açıkken pencere kapatıldı
	if m.hud.get_node_or_null("PlaytestSurvey"):
		m.hud.get_node("PlaytestSurvey").done.emit({"puan": 4})
	ok = await _kadar(func() -> bool: return not _kartlar().is_empty(), 5.0)
	_bak("çıkış kartı geldi", ok)
	if ok:
		_kartlar()[0].done.emit("back")
	await _bek(0.6)
	_bak("Geri'den sonra yol açıldı", Y.evre() == 1 and _sc() == m and not get_tree().paused, Y.evre())
	GameState.settings["playtest"] = false

	print("8 hedef tablodakinden farklı")
	m = await _ac(M)
	m.sonraki_yol = M
	m.bitir("24O.1")
	ok = await _kadar(func() -> bool: return _sc() != null and _sc() != m and _sc().scene_file_path == M, 15.0)
	_bak("bugünkü geçiş çalıştı", ok and Y.evre() == 0)
	print("  yol açılamazsa karartma geri gelir")
	m = await _ac(M)
	m.hud.fade_to(1.0, 0.0)
	await _bek(0.2)
	_bak("sonuçtan önceki karartma çalışır (yeniden oynanan bölüm)", m.hud._fade.color.a > 0.9)
	m.hud.set_fade(0.0)
	GameState.set_outcome(24, "24O.1")
	m.hud.fade_to(1.0, 0.0)
	await _bek(0.2)
	_bak("sonuçtan sonraki karartma tutuldu", m.hud._fade.color.a < 0.01)
	_bak("başka hedef: yol açılmadı, ekran karardı", not Y.basla(m, M) and m.hud._fade.color.a > 0.9)
	_bak("karanlık ekranda yol açılınca perde kalkar", Y.basla(m, N))
	await _bek(1.3)
	_bak("karartma 0", m.hud._fade.color.a < 0.01, m.hud._fade.color.a)
	print("9 yolda ana menü isteği")
	m = await _ac(M)
	await m.bitir("24O.1")
	await _bek(0.3)
	GameState.flags["kese"] = 91
	var ev: int = Y.evre()
	Y.degisiyor("res://scenes/chapter1.tscn")
	_bak("menüye çıkarken son durum yazıldı", ev == 1 and Y.evre() == 0 and int(GameState.read_auto()["sonraki"]["flags"].get("kese", 0)) == 91)
	print("10 girdap satırı: başlık karanlıkta, kapı karışmaz")
	var g := satir.duplicate(true)
	g["ortu"] = "girdap"
	T.deneme([g])
	m = await _ac(M)
	await m.bitir("24O.1")
	await _bek(0.3)
	_bak("serbest", Y.evre() == 1)
	Y.gec()
	await _kadar(func() -> bool: return m.player.focus_id == Y.ODAK, 8.0)
	m.player.interacted.emit(Y.ODAK)
	ok = await _kadar(func() -> bool: return _sc() != null and _sc() != m and _sc().scene_file_path == N and _sc().kart_dondu, 60.0)
	_bak("N bugünkü gibi açıldı", ok and Y.evre() == 0)

	print("11 kart çıkışta: bölümün kendi yürüyüşü, ışınlama geri alınır")
	var c := satir.duplicate(true)
	c["varis"]["kart"] = "cikis"
	T.deneme([c])
	m = await _ac(M)
	await m.bitir("24O.1")
	await _bek(0.3)
	Y.gec()
	await _kadar(func() -> bool: return m.player.focus_id == Y.ODAK, 8.0)
	m.player.interacted.emit(Y.ODAK)
	ok = await _kadar(func() -> bool: return _sc() != null and _sc() != m and _sc().scene_file_path == N and _sc().kart_dondu, 60.0)
	n = _sc()
	await _bek(1.5)
	_bak("bölüm sürüyor, oyuncu çıkışta, zeminde", ok and Y.evre() == 0 and n.is_processing() and n.player.global_position.distance_to(Vector3(12, 2, 2)) < 0.5, n.player.global_position)
	_bak("kayıtta yol var (ilk yazım)", GameState.read_auto().has("yol"), GameState.read_auto().get("yol", {}))

	print("12 yolda pencere kapatma: son kazanılan akçe kayıtta")
	T.deneme([satir])
	m = await _ac(M)
	await m.bitir("24O.1")
	await _bek(0.3)
	GameState.flags["kese"] = 95
	GameState.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	_bak("akçe kayıtta", int(GameState.read_auto()["sonraki"]["flags"].get("kese", 0)) == 95 and GameState.read_auto().has("yol"))
	_son()


func _kartlar() -> Array:
	return get_tree().root.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is PlaytestSend)


func _son() -> void:
	print("YOLP1 %s kalan=%d" % ["PASS" if kalan == 0 else "FAIL", kalan])
	Y.zorla = -1
	if not sonra.is_empty():
		for s: String in sonra:
			get_tree().root.add_child((load(s) as PackedScene).instantiate())
		return
	get_tree().quit(1 if kalan else 0)
