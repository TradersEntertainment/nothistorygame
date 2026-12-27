extends Node
## Açılış: hangi bölümün yükleneceğini seçer (varsayılan 1; test için --chapter=N ya da --chapter=10b).

func _ready() -> void:
	# --chapter=0: soğuk açılış (yeni oyunun ilk dakikası)
	var ch := GameState.start_chapter if GameState.start_chapter == 0 and GameState.start_scene == "" else maxi(GameState.start_chapter, 1)
	var path := GameState.start_scene if GameState.start_scene != "" else "res://scenes/chapter%d.tscn" % ch
	if not ResourceLoader.exists(path):
		# Bilinmeyen bölüm adı: oyuncu son geçerli bölüme düşer; sınamada sessizce başka bölüm koşup "PASS" yazması
		# hatayı gizliyordu (--chapter=36 → 15 açılıyor, doğrusu 36b)
		push_error("bilinmeyen bölüm: %s" % path)
		if GameState.autotest:
			print("AUTOTEST FAIL bilinmeyen bölüm %s" % path)
			get_tree().quit(1)
			return
		ch = clampi(ch, 1, GameState.LATEST_CHAPTER)
		path = "res://scenes/chapter%d.tscn" % ch
	if ch in preload("res://scripts/bolum_sirasi.gd").ORDER:
		GameState.ensure_defaults_for(12)     # kuşatma Bölüm 12 ile 13 arasındadır
		if path.ends_with("o.tscn"):
			GameState.flags["siege_side"] = "O"
	elif ch > 1:
		GameState.ensure_defaults_for(mini(ch, GameState.LATEST_CHAPTER))
	LoadingScreen.olcum_ac("acilis", true)      # G19: YUKLEMEAUDIT (yalnız ölçüm kipinde)
	get_tree().change_scene_to_file.call_deferred(path)
