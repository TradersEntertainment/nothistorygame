extends Node3D
## Ordugâh pazarında (6a) yürünemeyen, girilince çıkılamayan yer var mı: tezgâhların önü 0,1 m aralıkla taranır
var gun: CampDay

func _ready() -> void:
	gun = CampDay.new()
	add_child(gun)
	for i in 4:
		await get_tree().physics_frame
	var c := CharacterBody3D.new()
	var s := CollisionShape3D.new()
	var k := CapsuleShape3D.new()
	k.radius = 0.3
	k.height = 1.7
	s.shape = k
	s.position.y = 0.85
	c.add_child(s)
	c.collision_mask = 1
	add_child(c)
	await get_tree().physics_frame
	var xf := Transform3D(Basis(), Vector3(1.310454, 0.029306, 15.96526))
	c.global_position = xf.origin
	var hata := 0
	var S := preload("res://scripts/player/sikisma.gd")
	var y := S.bos_yer(c)
	print("PAZAR kaya ile direk arası: sıkışık=%s boş yer=%s orada sıkışık=%s" % [S.sikisik(c), y, S.sikisik(c, y)])
	hata += int(not S.sikisik(c) or y == Vector3.INF or S.sikisik(c, y))
	# Açık yerde ve tezgâhın dibinde (duvara yürürken) çalışmamalı
	for a: Vector3 in [Vector3(0, 0.03, 4.0), Vector3(-0.5, 0.03, 16.12)]:
		print("PAZAR ", a, " sıkışık=", S.sikisik(c, a))
		hata += int(S.sikisik(c, a))
	# Tarama: oyuncunun gezdiği alanda sıkışılan başka yer
	var n := 0
	var t := 0
	for ix in 220:
		for iz in 200:
			var g := Vector3(-22.0 + ix * 0.2, 0.0, -22.0 + iz * 0.2)
			g.y = CampDay.height(g.x, g.z) + 0.03
			t += 1
			if S.sikisik(c, g) and _sigar(c, k, g):
				n += 1
				if n <= 25:
					print("PAZAR sıkışılan ", g.snapped(Vector3.ONE * 0.01), " kurtuluş ", S.bos_yer(c, 2.2, g))
	print("PAZAR taranan=%d sıkışılan=%d" % [t, n])
	print("PAZAR BITTI hata=%d" % hata)
	get_tree().quit()


## Gövde burada bir katının içinde değil (yalnız değiyor): oyuncunun gerçekten girebileceği yer
func _sigar(c: CharacterBody3D, k: CapsuleShape3D, g: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var d := CapsuleShape3D.new()
	d.radius = 0.24
	d.height = 1.5
	q.shape = d
	q.exclude = [c.get_rid()]
	q.transform = Transform3D(Basis(), g + Vector3(0, 0.95, 0))
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()
