extends Node3D
## Garajda platforma her yerden yürünebiliyor mu (görüntüsüz): oyuncunun kapsülü 0,5 m'lik ızgaranın her boş noktasından platformun
## ortasına düz yürür (kayarak); 5 sn'de PLATFORM_BIN içine giremeyen nokta ve onu tutan engel yazılır.

func _ready() -> void:
	var g := Garage.new()
	add_child(g)
	for i in 5:
		await get_tree().physics_frame
	var b := CharacterBody3D.new()
	var s := CollisionShape3D.new()
	var k := CapsuleShape3D.new()
	k.radius = 0.3
	k.height = 1.75
	s.shape = k
	s.position.y = 0.875
	b.add_child(s)
	b.collision_mask = 1
	add_child(b)
	var hedef := Garage.PLATFORM_POS
	var iyi := 0
	var kotu := 0
	for ix in range(-7, 8):
		for iz in range(-5, 6):
			var p := Vector3(ix * 0.5, 0.05, iz * 0.5)
			b.global_position = p
			b.velocity = Vector3.ZERO
			await get_tree().physics_frame
			if b.test_move(b.global_transform, Vector3(0.01, 0, 0)) and b.test_move(b.global_transform, Vector3(-0.01, 0, 0)):
				continue      # engelin içi
			var tutan := ""
			var vardi := false
			for n in 300:
				var v := hedef - b.global_position
				v.y = 0.0
				if v.length() <= Garage.PLATFORM_BIN:
					vardi = true
					break
				b.velocity = v.normalized() * 2.6
				b.move_and_slide()
				if b.get_slide_collision_count() > 0:
					var c := b.get_slide_collision(0)
					tutan = "%s %s" % [(c.get_collider() as Node).get_parent().name, c.get_position().snappedf(0.1)]
			if vardi:
				iyi += 1
			else:
				kotu += 1
				print("P4PLATFORM tutuldu baş=%s son=%s engel=%s" % [p, b.global_position.snappedf(0.1), tutan])
	print("P4PLATFORM bitti: varan=%d tutulan=%d" % [iyi, kotu])
	get_tree().quit()
