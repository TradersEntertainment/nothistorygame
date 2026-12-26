extends Node
## Sirtta: kollar geliyor mu, bilekler ekranda nerede, bırakınca her şey geri geliyor mu (başsız mantık denemesi)

const Sirtta := preload("res://scripts/player/sirtta.gd")

func _ready() -> void:
	_dene.call_deferred()


func _dene() -> void:
	var pl := Player.new()
	add_child(pl)
	var s := Soldier.new(Color("b3262d"), "stand", "azap")
	add_child(s)
	s.global_position = Vector3(0, 0, -1.0)
	for i in 6:
		await get_tree().process_frame
	var n: Node3D = Sirtta.al(pl, s)
	await get_tree().create_timer(0.8, false).timeout
	var c := pl.camera
	print("SIRT kol=%d adam=%s fov=%.0f" % [n.kollar.size(), s.visible, c.fov])
	for h: HandRig in n.kollar:
		var t := h.global_transform
		for ad: String in ["bilek", "avuc", "on_kol", "dirsek"]:
			var p: Vector3 = t * ({"bilek": Vector3.ZERO, "avuc": Vector3(0, 0, -0.07), "on_kol": Vector3(0, 0, 0.18), "dirsek": Vector3(0, 0, 0.36)}[ad] as Vector3)
			var y := c.global_transform.affine_inverse() * p
			var k := tan(deg_to_rad(c.fov) * 0.5)
			print("SIRT %s %s yerel=%s ekran_x=%.2f ekran_y=%.2f (-1..1, x 1.78 kenar)" % [h.scale.x, ad, y, y.x / maxf(-y.z, 0.001) / k, y.y / maxf(-y.z, 0.001) / k])
		print("SIRT model=%s det=%.2f" % [h.model_mi(), h.transform.basis.determinant()])
	pl.rotation.y = 1.2
	pl.global_position += Vector3(2, 0, 1)
	await get_tree().process_frame
	await get_tree().process_frame
	print("SIRT adam gorunur=%s yerel=%s yuz=%.2f grab=%s metalar=%s" % [s.visible, pl.to_local(s.global_position), wrapf(s.global_rotation.y - pl.global_rotation.y, -PI, PI), pl._grab, s.has_meta("no_block")])
	n.birak()
	s.global_position = Vector3(5, 0, 5)
	await get_tree().process_frame
	print("SIRT birakinca adam=%s no_block=%s" % [s.global_position, s.has_meta("no_block")])
	await get_tree().create_timer(0.8, false).timeout
	print("SIRT birakti kaldi=%s hiz=%.2f pivot=%s" % [is_instance_valid(n), pl.speed_mult, pl.camera.get_node_or_null("CarryPivot")])
	get_tree().quit()
