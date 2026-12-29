extends Node
## ARAYÜZ ÖRNEĞİ: gerçek Hud ve GameMenu düğümleri, arkada oyundan çekilmiş bir kare. Bölüm açılmaz. Açan: C:/oyun/arac/tema_bak.sh
##   --tema=osmanli|bizans|buro|simdi  --ekran=oyun|menu|secim|ayar|bolum|yan|basarim|kunye|yuva|sor|tuslar  --dil=tr|en  --yakin=1.25 (arayüz ölçeği)
##   --alt=1.6 (altyazı boyu)  --an=0.1 (menü açılırken, sn)  --boy=1280x720  --ad=osmanli_oyun  --klasor=C:/…
##   --sonra=bizans (kutular açıkken tema değişir)
##   --seri="ekran=menu,tema=bizans,ad=x;ekran=ayar,ad=y"  aynı açılışta art arda kareler (oyunun betikleri bir kez derlenir)
## Kare çekilince kutusundan ya da ekrandan taşan yazılar "TASMA" diye, yazıların yeri ve rengi <cikti>.json'a yazılır (karşıtlık: arac/tema_olc.py).
const Tema := preload("res://scripts/ui/tema.gd")
const ARKA := {"osmanli": "C:/oyun/kare/as9/9_kumes.jpg", "bizans": "C:/oyun/kare/kapak/24_g3.jpg", "buro": "C:/oyun/kare/b44_3_b.jpg", "simdi": "C:/oyun/kare/b44_3_b.jpg"}
## tema: [konuşan, söz, hedef, istem, uyarı, seçim sorusu, seçenekler, bölüm, sahne]
const ORNEK := {
	"osmanli": ["SPK_KADRI", "D9_KADRI_OFFER_2", "UI_OBJ9_GATE2", "UI_PROMPT9_SHOO", "UI_QTE20_COVER", "", ["UI_CH12_CANNON_A", "UI_CH12_CANNON_B", "UI_CH12_CANNON_C", "UI_CH12_CANNON_D"], 9],
	"bizans": ["SPK_THEODOROS", "D23_TH_01", "UI_OBJ23_IMPARATORA", "UI_PROMPT23_CEVIR", "UI_QTE24_LIFT", "", ["UI_CH9_ACCEPT_THEODOROS", "UI_C23_CARD", "UI_CH9_DECLINE"], 23],
}
var ayar := {"tema": "osmanli", "ekran": "oyun", "dil": "tr", "yakin": "1", "alt": "1", "an": "", "boy": "", "ad": "ornek", "sonra": "", "klasor": "D:/oyun_gecici/arayuz/kare", "seri": ""}
var kat: CanvasLayer
var hud: Hud
var _yol := ""


func _init() -> void:
	_an("betik")


func _ready() -> void:
	_an("sahne")
	for a in OS.get_cmdline_args() + OS.get_cmdline_user_args():
		var q := a.trim_prefix("--").split("=", true, 1)
		if q.size() == 2 and ayar.has(q[0]):
			ayar[q[0]] = q[1]
	process_mode = PROCESS_MODE_ALWAYS
	var ilk := ayar.duplicate()
	for s: String in (str(ayar.seri).split(";", false) if ayar.seri != "" else PackedStringArray([""])):
		ayar = ilk.duplicate()
		for q in s.split(",", false):
			ayar[q.get_slice("=", 0)] = q.get_slice("=", 1)
		await _cek()
	get_tree().quit()


func _cek() -> void:
	_yol = "%s/%s.jpg" % [ayar.klasor, ayar.ad]
	if is_instance_valid(hud):
		get_tree().paused = false
		hud.queue_free()
		kat.queue_free()
		await _kare(2)
	if ayar.boy != "":
		get_window().size = Vector2i(int(str(ayar.boy).get_slice("x", 0)), int(str(ayar.boy).get_slice("x", 1)))
	TranslationServer.set_locale(ayar.dil)
	GameState.settings["subs"] = float(ayar.alt)
	get_tree().root.content_scale_factor = float(ayar.yakin)
	var o: Array = ORNEK.get(ayar.tema, ORNEK.osmanli)
	GameState.current_chapter = o[7]
	GameState.play_time = 4210.0
	var arka := TextureRect.new()
	arka.texture = ImageTexture.create_from_image(Image.load_from_file(ARKA[ayar.tema]))
	arka.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arka.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	arka.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	kat = CanvasLayer.new()
	kat.layer = -5
	add_child(kat)
	kat.add_child(arka)
	var t0 := Time.get_ticks_usec()
	Tema.sec(ayar.tema)
	Tema.kutu("konusma")
	print("TEMABAK tema hazır %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	hud = Hud.new()
	hud.menu_kapali = true
	GameState.autotest = true      # üç kişinin portresi önden kurulmasın: örnek hızlı açılsın
	add_child(hud)
	GameState.autotest = false
	_an("hud")
	hud.set_fade(0.0)
	hud._fade.visible = false
	hud.minimap.visible = false
	await _kare(3)
	_an("ilk kareler")
	if ayar.ekran in ["oyun", "secim"]:
		hud._show_line(o[0], tr(o[1]), true)
		hud.set_objective(tr(o[2]))
		if ayar.ekran == "oyun":
			_an("söz")
			hud.set_prompt(tr(o[3]))
			var u := Tema.uyari(tr(o[4]))      # hazır parça: hud'un kendi uyarısına sonraki adımda takılacak
			hud.add_child(u)
			u.reset_size()
			u.position = Vector2((get_viewport().get_visible_rect().size.x - u.size.x) * 0.5, minf(get_viewport().get_visible_rect().size.y * 0.5 + 116.0, hud._sub_box.position.y - u.size.y - 10.0))
		else:
			hud.choose(o[6])
			await _kare(1)
			Tema.secim_giydir(hud._choice_box, ["1", "2", "3", "4"])
			await _kare(1)
			hud._choice_box.position.y -= 26.0
			var ilk: Button = hud._choice_box.get_children().filter(func(c: Node) -> bool: return c is Button)[1]
			ilk.add_theme_stylebox_override("normal", Tema.kutu("secim_satir_secili"))
	else:
		get_tree().paused = true
		var m := GameMenu.new("pause")
		m.title_font = hud._title_font
		var t1 := Time.get_ticks_usec()
		hud.add_child(m)
		await _kare(2)
		print("TEMABAK menü kuruldu %.1f ms" % ((Time.get_ticks_usec() - t1) / 1000.0))
		match ayar.ekran:
			"ayar": m.show_settings()
			"bolum": m.show_chapters(GameState.run_data())
			"yan": m.show_quests()
			"basarim": m.show_achievements()
			"kunye": m.show_credits()
			"yuva": m.show_slots(true)
			"sor": m._confirm(tr("UI_MENU_RESTART_CONFIRM"), func() -> void: pass)
			"tuslar": m.show_keys()
	if ayar.an != "":
		var t2 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t2 < float(ayar.an) * 1000.0:
			await get_tree().process_frame
	else:
		var t3 := Time.get_ticks_msec()
		var k0 := Engine.get_process_frames()
		while Time.get_ticks_msec() - t3 < 1300 or Engine.get_process_frames() - k0 < 25:      # portre kurulsun, kutular belirsin
			await get_tree().process_frame
	if ayar.sonra != "":      # açık kutular tema değişince yerinde değişiyor mu
		Tema.sec(ayar.sonra)
		await _kare(3)
	_an("bekleme bitti")
	await RenderingServer.frame_post_draw
	var g := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(str(ayar.klasor))
	g.save_jpg(_yol, 0.94)
	_denetle(g.get_size())
	print("TEMABAK kare ", _yol, " ", g.get_size())


func _an(ad: String) -> void:
	print("TEMABAK %5.1f sn %s" % [Time.get_ticks_msec() / 1000.0, ad])


func _kare(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Görünen her yazı: ekranın ve içinde durduğu kutunun dışına taşıyor mu; yeri ve rengi ölçüm için yazılır
func _denetle(boy: Vector2i) -> void:
	var ekran := get_viewport().get_visible_rect()
	var k := Vector2(boy) / ekran.size
	var cikan: Array = []
	for c: Control in find_children("*", "Control", true, false):
		if not (c is Label or c is Button) or not c.is_visible_in_tree() or str(c.get("text")) == "" or c.self_modulate.a < 0.1:
			continue
		var r := c.get_global_rect()
		var kirpan := false
		var p := c.get_parent()
		while p is Control:
			if p is ScrollContainer:
				kirpan = not (p as Control).get_global_rect().encloses(r)
			elif p is PanelContainer and not (p as Control).get_global_rect().grow(1.0).encloses(r) and not kirpan:
				print("TASMA kutudan: ", str(c.get("text")).left(50), " ", r, " kutu ", (p as Control).get_global_rect())
			p = p.get_parent()
		if kirpan:
			continue
		if not ekran.grow(0.5).encloses(r):
			print("TASMA ekrandan: ", str(c.get("text")).left(50), " ", r)
		if c is Label and (c as Label).get_visible_line_count() < (c as Label).get_line_count():
			print("TASMA satır gizli: ", str(c.get("text")).left(50))
		cikan.append({"yazi": str(c.get("text")).left(40), "r": [r.position.x * k.x, r.position.y * k.y, r.size.x * k.x, r.size.y * k.y], "renk": c.get_theme_color("font_color").to_html()})
	var f := FileAccess.open(_yol.get_basename() + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify(cikan))
