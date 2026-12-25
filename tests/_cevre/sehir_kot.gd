extends Node
## Hub ve saray çevresinde arazi kotu (hub yereli): kamera noktası seçmek için
func _ready() -> void:
	var hub: Transform3D = SurHub.hub_v2()
	IstSehir.v2 = true
	for o: Array in [["hub", Vector3.ZERO, [Vector2(-12, -1.5), Vector2(-14, 3), Vector2(-8, -5), Vector2(-20, -15), Vector2(-45, -5), Vector2(6, -14), Vector2(6, 20), Vector2(-20, 14), Vector2(-14, -40), Vector2(6, 45), Vector2(-3, 5)]],
			["saray", SurHub.SARAY_OFS, [Vector2(-1.9, 47.6), Vector2(1.4, 44.2), Vector2(12, 24), Vector2(12, 17), Vector2(20, -6), Vector2(34, 6), Vector2(-12, 26), Vector2(-22, 36), Vector2(14, 16), Vector2(30, -14)]]]:
		for p: Vector2 in o[2]:
			var w := hub * ((o[1] as Vector3) + Vector3(p.x, 0, p.y))
			print("KOT %s %s arazi=%.2f" % [o[0], p, IstGeo.h(w.x, w.z) - hub.origin.y])
	get_tree().quit()
