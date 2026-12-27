extends Node3D
## Örtülü geçiş denemesinin "bölümü": karartmayla açılır, başlık kartı gösterir, sonra karartmayı kaldırır (bölümler gibi).
## Kurulumu 1,2 sn ana iş parçacığını tutar ve bölümler gibi nabız atar.
const YAW := 1.0
var player: Player
var hud: Hud


func _ready() -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 1200:
		OS.delay_msec(20)
		LoadingScreen.nabiz("deneme")
	_zemin()
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	_run()


func _zemin() -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(60, 1, 60)
	c.shape = s
	b.add_child(c)
	b.position.y = -0.5
	add_child(b)


func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([["Deneme", 44, Color("f2e6c9")]], 0.6)
	player.global_position = Vector3(2, 0.05, 3)
	player.rotation.y = YAW
	player.frozen = false
	hud.fade_to(0.0, 0.5)
