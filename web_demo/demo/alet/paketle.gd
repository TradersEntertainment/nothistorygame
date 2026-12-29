extends SceneTree
## Dil ses paketleri: ses/<dil>/*.mp3 → <çıktı>/ses_<dil>.pck (içinde res://ses/<dil>/X.mp3). Kabuk yalnız seçilen dilinkini indirir.
## godot --headless --path C:/oyun/web/demo -s alet/paketle.gd -- <çıktı klasörü>

func _init() -> void:
	var cik := OS.get_cmdline_user_args()[0]
	for dil in DirAccess.get_directories_at("res://ses"):
		if dil.length() != 2:
			continue
		var p := PCKPacker.new()
		p.pck_start("%s/ses_%s.pck" % [cik, dil])
		var n := 0
		for f in DirAccess.get_files_at("res://ses/" + dil):
			if f.ends_with(".mp3"):
				p.add_file("res://ses/%s/%s" % [dil, f], ProjectSettings.globalize_path("res://ses/%s/%s" % [dil, f]))
				n += 1
		p.flush()
		print("PAKET ses_%s.pck: %d soz" % [dil, n])
	quit()
