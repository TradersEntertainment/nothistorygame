extends Node
## Oyunun kendi ana sahnesini (bölüm, --chapter= --autotest) tests/_fxe/an_dizi.gd şerit aracıyla açar (YAKINDIZI ortamı).
var _aday: Resource


func _ready() -> void:
	var kok := get_tree().root
	# MODEL_ADAY=<ad>=<sahne.scn>: kadro modelinin onarılmış adayını assets'e dokunmadan oyunda dener (ağ önbelleği de ayrı)
	if OS.has_environment("MODEL_ADAY"):
		var a := OS.get_environment("MODEL_ADAY").split("=")
		_aday = ResourceLoader.load(a[1], "PackedScene", ResourceLoader.CACHE_MODE_IGNORE)
		_aday.take_over_path("res://assets/models/g/kadro/%s.glb" % a[0])
		var gd = load("res://scripts/npc/g_deri.gd")
		gd._sahne[a[0]] = _aday      # bu düğüm sahne geçişinde silinir: aday yalnız burada tutulunca düşüyor, oyun asıl modeli yüklüyordu
		gd._glb_md5[a[0]] = "aday3-" + a[1].get_file() + FileAccess.get_md5(a[1])
	var eski := kok.get_node_or_null("YakinDizi")
	if eski != null:
		eski.name = "YakinDiziEski"
		eski.queue_free()
	if OS.has_environment("YAKINDIZI"):
		var yd: Node = load("res://tests/_fxe/an_dizi.gd").new()
		yd.name = "YakinDizi"
		kok.add_child.call_deferred(yd)
	if OS.has_environment("IS_YER"):
		kok.add_child.call_deferred(load("res://tests/_fxe/is_yer.gd").new())
	get_tree().change_scene_to_file.call_deferred(str(ProjectSettings.get_setting("application/run/main_scene")))
