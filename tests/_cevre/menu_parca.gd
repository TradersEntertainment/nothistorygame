extends Node
## Menü sayfalarının açılış karesi neye gidiyor (menu_olc.gd'nin yanında, elle incelemek için): parça parça süre yazar.


func _sure(ad: String, f: Callable) -> void:
	var t := Time.get_ticks_usec()
	f.call()
	print("PARCA %s ms=%.1f" % [ad, (Time.get_ticks_usec() - t) / 1000.0])


func _ready() -> void:
	await get_tree().process_frame
	var kapak := []
	for f in DirAccess.get_files_at("res://assets/art/covers"):
		if f.ends_with(".jpg.import"):
			kapak.append("res://assets/art/covers/" + f.trim_suffix(".import"))
	print("PARCA kapak=%d" % kapak.size())
	_sure("exists", func():
		for k in kapak: ResourceLoader.exists(k))
	_sure("exists2", func():
		for k in kapak: ResourceLoader.exists(k))
	var KR: GDScript = load("res://scripts/ui/kapak_resmi.gd")
	_sure("kucuk", func():
		for k in kapak: KR.kucuk(k))
	_sure("has_cached", func():
		for k in kapak: ResourceLoader.has_cached(KR.kucuk(k)))
	_sure("sahne_exists", func():
		for i in 45: ResourceLoader.exists("res://scenes/chapter%d.tscn" % i))
	var GM: GDScript = load("res://scripts/ui/game_menu.gd")
	var m: Node = GM.new("main")
	add_child(m)
	for i in 3:
		await get_tree().process_frame
	var s := {}
	for n in range(1, 16):
		s[n] = {"scene": "res://scenes/chapter%d.tscn" % n, "outcomes": {}, "flags": {}}
	for n: int in load("res://scripts/bolum_sirasi.gd").ORDER:
		s[n] = {"scene": "res://scenes/chapter%d.tscn" % n, "outcomes": {}, "flags": {}}
	var veri := {"snapshots": s, "chapter": 15, "play_time": 1000.0}
	var BS: GDScript = load("res://scripts/bolum_sirasi.gd")
	_sure("chapter_title x44", func():
		for n: int in s: GM.chapter_title(n, s[n]["scene"]))
	_sure("translate x44", func():
		for n: int in s: TranslationServer.translate("UI_CH%dO_TITLE" % n))
	_sure("translate_yok x44", func():
		for n: int in s: TranslationServer.translate("UI_CH%dOYOK_TITLE" % n))
	_sure("number_of x44", func():
		for n: int in s: BS.number_of(n, "O"))
	_sure("display_no x44", func():
		for n: int in s: get_node("/root/GameState").display_no(n))
	_sure("_scene_of x44", func():
		for n: int in s: GM._scene_of(veri, n))
	_sure("reached", func(): get_node("/root/GameState").reached_chapters(veri))
	_sure("_button x44", func():
		for n: int in s: m._button("deneme %d" % n, func(): pass))
	_sure("confirm_tr x44", func():
		for n: int in s: tr("UI_MENU_REWIND_CONFIRM"))
	_sure("scene_path x44", func():
		for n: int in s: BS.scene_path(n, "O"))
	_sure("sayfa_yazi x44", func():
		for n: int in s: BS.sayfa_yazi("SIEGE_DATE", n, "O"))
	_sure("cached_yukle", func():
		for k in kapak: KR.koy(TextureRect.new(), k))
	await get_tree().process_frame
	m.show_root()
	_sure("show_chapters", func(): m.show_chapters(veri))
	for i in 60:
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		if ms > 20.0:
			print("PARCA bolumler kare=%d ms=%.1f" % [i, ms])
	m.show_root()
	await get_tree().process_frame
	_sure("show_chapters2", func(): m.show_chapters(veri))
	var CM: GDScript = load("res://scripts/ui/creator_menu.gd")
	var c: Node = CM.new(null)
	_sure("creator_ready", func(): add_child(c))
	for i in 60:
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		if ms > 20.0:
			print("PARCA yaratici kare=%d ms=%.1f" % [i, ms])
	_sure("cr_kur", func():
		var cr: Node = load("res://scripts/ui/canli_resim.gd").new()
		cr.kur(0.34, false)
		add_child(cr))
	var DV: GDScript = load("res://scripts/veri/dosya_var.gd")
	var fark := 0
	for y: String in kapak + ["res://assets/art/covers/yok.jpg"]:
		for z: String in [y, "res://assets/art/covers/kucuk/" + y.get_file()]:
			fark += int(DV.var_mi(z) != ResourceLoader.exists(z))
	for i in 60:
		for e in ["", "o", "b", "y"]:
			var z := "res://scenes/chapter%d%s.tscn" % [i, e]
			fark += int(DV.var_mi(z) != ResourceLoader.exists(z))
	print("PARCA dosya_var fark=%d" % fark)
	var adlar := PackedStringArray()
	for n: int in s:
		adlar.append("%s|%s|%d|%d" % [GM.chapter_title(n, s[n]["scene"]), get_node("/root/GameState").display_no(n), BS.number_of(n, "O"), BS.number_of(n, "B")])
	print("PARCA adlar ozet=%s" % " ".join(adlar).md5_text())
	# Ayarlar sayfasındaki Tolga
	var tq: Node = null
	var k2 := [null]
	_sure("TolgaQuips yukle", func(): k2[0] = load("res://scripts/ui/tolga_quips.gd"))
	_sure("TolgaQuips new", func(): k2[0] = k2[0].new())
	tq = k2[0]
	_sure("TolgaQuips add_child", func(): m.add_child(tq))
	for i in 12:
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		print("PARCA quips kare=%d ms=%.1f" % [i, (Time.get_ticks_usec() - t) / 1000.0])
	tq.setting_changed("open", true)
	for i in 60:
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		if Time.get_ticks_usec() - t > 20000:
			print("PARCA laf kare=%d ms=%.1f" % [i, (Time.get_ticks_usec() - t) / 1000.0])
	var ps: PackedScene
	_sure("tolga2.glb yukle", func(): ps = load("res://assets/models/g/kadro/tolga2.glb"))
	var st: Node = load("res://scripts/ui/portrait_studio.gd").new()
	_sure("portre studyo", func(): add_child(st))
	var bak: Dictionary = load("res://scripts/ui/portrait_looks.gd").look("SPK_TOLGA")
	var kutu := [null]
	_sure("Person.new", func(): kutu[0] = load("res://scripts/npc/person.gd").new(bak["p"]))
	var kisi: Node3D = kutu[0]
	kisi.set_meta("portrait_double", true)
	kisi.set_meta("spk", "SPK_TOLGA")
	kisi.set_meta("gderi_portre", true)
	_sure("add_child", func(): st.get("_stage").add_child(kisi))
	_sure("hemen", func(): load("res://scripts/npc/g_deri.gd").hemen(kisi))
	_sure("ikinci", func(): st.show_for("SPK_TOLGA"))
	var eski := 0
	for n: int in s:
		var b := String(s[n]["scene"]).get_file().get_basename()
		var t := String(TranslationServer.translate("UI_CH%d_TITLE" % n))
		if t == "UI_CH%d_TITLE" % n:
			continue
		if "—" in t:
			t = t.split("—")[-1].strip_edges()
		if t == t.to_upper():
			var out := t.substr(0, 1)
			for i in range(1, t.length()):
				var prev: String = t[i - 1]
				out += t[i] if (prev.is_valid_int() or prev == "-") else BS.lower(t[i])
			t = out
		eski += int(t != GM.chapter_title(n, b))
	print("PARCA baslik fark=%d" % eski)
	print("PARCA TAMAM")
	get_tree().quit()
