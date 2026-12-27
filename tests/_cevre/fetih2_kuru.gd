extends "res://tests/_cevre/fetih_oyna.gd"
## fetih_oyna.gd'nin görüntüsüz provası: kare almaz, senaryonun akışını başsız sınar. kapak_aday içinden:
##   bassiz.sh res://tests/_cevre/kapak_aday.tscn --bolum=18b … '--kod=load("res://tests/_cevre/fetih2_kuru.gd").new().basla(ch, pl, "C:/…senaryo.gd", "user://f2")'


func kare(ad: String) -> void:
	n += 1
	var c: Camera3D = get_viewport().get_camera_3d()
	print("KURU %d %s faz=%s t=%.0f goz=%s bakis=%s" % [n, ad, ch.get("phase") if is_instance_valid(ch) else "", t,
		c.global_position.snapped(Vector3.ONE * 0.1) if c else Vector3.ZERO, (-c.global_basis.z).snapped(Vector3.ONE * 0.01) if c else Vector3.ZERO])
	await get_tree().process_frame
