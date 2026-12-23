extends Node
## Otomatik koşu, yeni görünüş açık: kitte henüz olmayan parçaları veren `vekil`i bağlar, sonra oyunun ana sahnesine geçer.
##   godot --headless --path . res://docs/_kanit_semt/s3/arac/bogazkesen/oto.tscn -- --chapter=33o --autotest[=wide|=fall] --semt=rumeli_hisari vekil=DOSYA
var _tut: GDScript


func _ready() -> void:
	_tut = load("res://scripts/world/ist/semt/ozel_bogazkesen.gd")
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("vekil="):
			_tut.set("vekil", load(a.trim_prefix("vekil=")))
	get_tree().root.set_meta("bogaz_ozel", _tut)          # sahne değişince betik (ve vekili) bellekte kalsın
	get_tree().change_scene_to_file.call_deferred(ProjectSettings.get_setting("application/run/main_scene"))
