extends Node
## Her bölümün sahnesi için BolumSirasi.sonraki_sahne ne diyor; kayda (GameState.flags) dokunmuyor mu. Başsız koşar.


func _ready() -> void:
	await get_tree().process_frame
	GameState.deneme_kosusu = true
	var hata := 0
	var adlar := Array(DirAccess.get_files_at("res://scenes")).filter(func(f: String) -> bool: return f.begins_with("chapter") and f.ends_with(".tscn"))
	for yan in ["O", "B"]:
		GameState.ensure_defaults_for(12)
		GameState.flags["siege_side"] = yan
		for f: String in adlar:
			if f.trim_suffix(".tscn").ends_with("o") != (yan == "O") and f.trim_prefix("chapter").to_int() >= 17:
				continue
			var s := (load("res://scenes/" + f) as PackedScene).instantiate()
			var once := str(GameState.flags)
			var p: String = load("res://scripts/bolum_sirasi.gd").sonraki_sahne(s)
			var iyi := once == str(GameState.flags) and (p == "" or ResourceLoader.exists(p))
			hata += int(not iyi)
			print("SONRAKI %s %s -> %s%s" % [yan, f.get_basename(), p.get_file().get_basename() if p != "" else "-", "" if iyi else "  HATA"])
			s.free()
	print("SONRAKI TAMAM hata=%d" % hata)
	get_tree().quit()
