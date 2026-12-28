extends RefCounted
## Oyuncuyu gözle görülür biçimde savurur: patlama, geri tepme, düşen taş. (Tek karede 3,5 m öteye konuyordu: ışınlanma gibi.)
## Yolunda duvar varsa orada durur; hızlı başlar, ağırlaşarak biter.
##   const Savrul := preload("res://scripts/level/savrul.gd")
##   Savrul.it(player, player.global_position - patlama, 3.5, 0.4, EdirneYard.ground_y)


## yon: savrulma yönü (yatayı alınır); m: yol; zemin: func(x, z) -> float, verilmezse oyuncunun yüksekliği değişmez
static func it(player: Player, yon: Vector3, m: float, sn := 0.4, zemin := Callable()) -> void:
	yon.y = 0.0
	yon = yon.normalized() if yon.length() > 0.05 else player.global_basis.z
	if Stage.fast():
		_adim(player, yon * m, zemin)
		return
	var gitti := 0.0
	var t := 0.0
	while t < sn:
		await player.get_tree().physics_frame
		if not is_instance_valid(player) or not player.is_inside_tree():
			return
		if player.get_tree().paused:
			continue
		t += player.get_physics_process_delta_time()
		var u := clampf(t / sn, 0.0, 1.0)
		var yol := m * (1.0 - pow(1.0 - u, 2.2))
		var ad := yon * (yol - gitti)
		gitti = yol
		var c := player.move_and_collide(ad, true)
		if c != null and c.get_normal().y < 0.6:
			return
		_adim(player, ad, zemin)


static func _adim(player: Player, ad: Vector3, zemin: Callable) -> void:
	var p := player.global_position + ad
	if zemin.is_valid():
		p.y = float(zemin.call(p.x, p.z)) + 0.05
	player.global_position = p
