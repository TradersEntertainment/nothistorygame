extends RefCounted
## Savaş ekibi: oyuncu ovadan hendeğe düşebilir mi, düşerse çıkabilir mi (kara surları bölümleri)
func kos(ch: Node, pl: Player) -> void:
	await ch.get_tree().create_timer(3.0).timeout
	var sur = ch.get("sur")
	if sur == null or sur.eski_mi:
		print("DIP sur yok")
		ch.get_tree().quit()
		return
	var s := ""
	for x in range(-40, 41, 5):
		var y: float = sur.ova_y() + 0.15
		var engel := pl.test_move(Transform3D(Basis(), Vector3(x, y, sur.hendek_z1() + 1.5)), Vector3(0, 0, -3.5))
		s += "%d:%s " % [x, "kapali" if engel else "ACIK"]
	print("DIP ova kiyisi dip_y=%.1f ova_y=%.1f teras_y=%.1f z=%.1f..%.1f | %s" % [sur.hendek_dip_y(), sur.ova_y(), sur.teras_y(), sur.hendek_z0(), sur.hendek_z1(), s])
	ch.get_tree().quit()
