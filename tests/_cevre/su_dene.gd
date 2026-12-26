extends Node3D
## Ortak su parçasının görüntüsüz sınaması (scripts/player/su.gd): bassiz.sh res://tests/_cevre/su_dene.tscn
var p: Player
var su: Node
var olay: Array[String] = []

func _kutu(c: Vector3, s: Vector3, egim := 0.0) -> void:
	var b := StaticBody3D.new()
	var k := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = s
	k.shape = bx
	b.add_child(k)
	add_child(b)
	b.position = c
	b.rotation.z = egim

func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn, true, true).timeout

func _yaz(ad: String, ok: bool) -> void:
	print("SU %s %s  y=%.2f x=%.2f yuzuyor=%s nefes=%.2f olay=%s" % ["OK " if ok else "HATA", ad, p.global_position.y, p.global_position.x, su.yuzuyor, su.nefes, olay])

func _ready() -> void:
	_kutu(Vector3(-5, -2, 0), Vector3(10, 5, 20))              # rıhtım: üstü +0,5, kenarı x=0
	_kutu(Vector3(10, -5, 0), Vector3(40, 1, 20))              # derin dip
	_kutu(Vector3(16, -2.2, 0), Vector3(14, 1, 20), 0.33)      # kıyıya yükselen kum
	p = Player.new()
	add_child(p)
	su = (load("res://scripts/player/su.gd") as GDScript).call("kur", self, 0.0)
	su.girdi.connect(func() -> void: olay.append("girdi"))
	su.cikti.connect(func(_y: Vector3) -> void: olay.append("cikti"))
	p.global_position = Vector3(-1.0, 0.6, 0)
	p.rotation.y = -PI / 2.0      # +x'e bakar
	await _bekle(0.8)
	_yaz("kiyida", not su.yuzuyor and p.is_on_floor())
	Input.action_press("move_forward")
	await _bekle(2.6)
	_yaz("dustu, yuzuyor", su.yuzuyor and absf(p.global_position.y + 1.42) < 0.15 and olay == ["girdi"])
	Input.action_press("dive")
	await _bekle(0.05)
	Input.action_release("dive")
	await _bekle(0.9)
	_yaz("dalista", p.global_position.y < -2.2)
	await _bekle(2.4)
	_yaz("yuzeyde", p.global_position.y > -1.6)
	for i in 14:
		await _bekle(0.5)
		if not su.yuzuyor:
			break
	_yaz("sigda ayakta", not su.yuzuyor and p.gravity_on and not p.floating and olay == ["girdi", "cikti"])
	await _bekle(0.9)
	_yaz("kumsala yurudu", p.global_position.y > -0.9 and p.is_on_floor() and not su.yuzuyor)
	# geri: rıhtıma tırmanır
	Input.action_release("move_forward")
	olay.clear()
	p.global_position = Vector3(4.0, -0.7, 0)
	p.rotation.y = PI / 2.0
	await _bekle(1.0)
	Input.action_press("move_forward")
	for i in 14:
		await _bekle(0.5)
		if olay.size() > 1:
			break
	Input.action_release("move_forward")
	await _bekle(0.4)
	_yaz("rihtima cikti", p.global_position.y > 0.4 and p.global_position.x < 0.1 and not p.frozen and not su.yuzuyor)
	# donmuş oyuncu son kuru yere kendi döner
	olay.clear()
	p.global_position = Vector3(5.0, -0.7, 2.0)
	p.velocity = Vector3(0, -6, 0)
	await _bekle(0.3)
	p.frozen = true
	for i in 16:
		await _bekle(0.5)
		if olay.size() > 1:
			break
	_yaz("donukken kendi dondu", p.global_position.y > 0.4 and p.frozen and olay == ["girdi", "cikti"])
	p.frozen = false
	await _bekle(0.5)
	# tavan altında (mahzen) su sayılmaz
	olay.clear()
	_kutu(Vector3(8, -1.2, 6), Vector3(6, 0.3, 6))
	p.global_position = Vector3(8, -4.4, 6)
	await _bekle(0.6)
	_yaz("mahzende yuzmez", not su.yuzuyor and olay.is_empty())
	print("SU BITTI")
	get_tree().quit()
