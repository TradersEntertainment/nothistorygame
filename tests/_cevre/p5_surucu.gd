extends "res://tests/_cevre/kurcala.gd"
## Kurcalayan oyuncunun tur hâli (p5_tur.gd): ayarı komut satırından değil sözlükten alır, bitince oyunu kapatmaz, tura haber verir.
signal tur_bitti
var s := {}


func kos() -> void:
	bolum = str(s["b"])
	evre = str(s.get("evre", ""))
	kip = str(s.get("kip", ""))
	hiz = float(s.get("hiz", 1.0))
	oyun_sure = float(s.get("oyun", 180.0))
	sure = Time.get_ticks_msec() / 1000.0 + float(s.get("sure", 500.0))
	takili_son = int(s.get("takili", 4))
	film_ara = float(s.get("ara", 2.0))
	film_yol = str(s["film"])
	uslu = true
	DirAccess.make_dir_recursive_absolute(film_yol)
	film = load("res://tests/_cevre/oyuncu_film.gd").new()
	film.kl = film_yol
	film.b = self
	film.ara = film_ara
	add_child(film)
	rng.seed = int(s.get("tohum", 1)) * 7919
	beceri = load("res://tests/_cevre/oyuncu_beceri.gd").new(self)
	sira = []
	GameState.autotest = evre != ""
	GameState.autotest_variant = str(s.get("tur", ""))
	GameState.ensure_defaults_for(maxi(1, bolum.to_int()))
	GameState.skip_title = true
	for k: String in (s.get("bayrak", {}) as Dictionary):
		GameState.flags[k] = s["bayrak"][k]
	get_tree().node_added.connect(_eklendi)
	var eski := get_tree().current_scene
	var yol := "res://scenes/chapter%s.tscn" % bolum
	GameState.change_scene(yol, false)
	# Önceki bölüm sahneden kalkmadan başlanmaz: ikinci bölümün filmi eski bölümde çekiliyordu
	while get_tree().current_scene == null or get_tree().current_scene == eski or get_tree().current_scene.scene_file_path != yol:
		await get_tree().process_frame
	t0_ms = Time.get_ticks_msec()
	sure = t0_ms / 1000.0 + float(s.get("sure", 500.0))      # yükleme süreden yenmez


func _bitir(neden: String) -> void:
	if bitti:
		return
	bitti = true
	print("KB %s OZET %s | oyun %.0f sn, gercek %d sn | %s" % [bolum, neden, t, (Time.get_ticks_msec() - t0_ms) / 1000, str(sayac)])
	if film != null:
		film.son_yaz(neden)
	for k in tuslar.keys():
		birak(k)
	get_tree().node_added.disconnect(_eklendi)
	tur_bitti.emit()
