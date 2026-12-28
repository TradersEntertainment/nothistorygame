extends Node
## Motor 4.4.1 tuzağı: iş parçacığında istenen dosya (load_threaded_request) bir kez alındıktan (load) sonra içindeki klip değiştirilip
## bırakılırsa, isteği kapatan load_threaded_get bırakılmış klibe yeniden bağlanır (boş belleğe erişim, çökme: 28 Aralık, 30o).
## TUT=1: eski klipler ModelBellek.tut ile elde tutulur → hatasız olmalı. bassiz.sh res://tests/_cevre/onden_cokme_dene.tscn


func _ready() -> void:
	var y := "res://assets/models/g/kadro/%s.glb" % (OS.get_environment("AD") if OS.has_environment("AD") else "biz_erkek")
	print("ONDENCOK istek ", ResourceLoader.load_threaded_request(y, "", true))
	var ps := load(y) as PackedScene
	var n := ps.instantiate()
	var ap := n.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var lib := ap.get_animation_library(&"")
	var say := 0
	for an in lib.get_animation_list():
		var a := lib.get_animation(an)
		if OS.has_environment("TUT"):
			load("res://scripts/npc/model_bellek.gd").tut(a)
		lib.add_animation(an, a.duplicate())
		a = null
		say += 1
	for i in 2000:      # bırakılan yerin üstüne yazılsın
		Curve.new()
	print("ONDENCOK degisen klip ", say)
	ResourceLoader.load_threaded_get(y)
	print("ONDENCOK bitti")
	n.free()
	get_tree().quit()
