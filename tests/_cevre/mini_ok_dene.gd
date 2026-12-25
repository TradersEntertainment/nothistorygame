extends Node
## Mini haritada hedefin yönü (kapak_once.sh 8y içinden: v2 dünyası, haritada sağ = doğu): hedef oyuncunun önüne, sağına, soluna,
## arkasına konur; ekrandaki baklava da orada olmalı. Kareler C:/oyun/kare/ajan/acikdunya/mini_*.jpg, satırlar "MINI …"


func kos(ch: Node) -> void:
	var hud: Hud = ch.hud
	var pl: Player = ch.player
	var t := Time.get_ticks_msec()
	while (hud.is_faded() or hud.cinematic) and Time.get_ticks_msec() - t < 60000:
		await get_tree().process_frame
	hud.set_cinematic(false)
	hud.set_fade(0.0)
	var mm: Control = hud.minimap
	var hata := 0
	for i in 2:
		pl.rotation.y = [0.6, -2.2][i]
		for d: Array in [["on", Vector3.FORWARD, Vector2.UP], ["sag", Vector3.RIGHT, Vector2.RIGHT], ["sol", Vector3.LEFT, Vector2.LEFT], ["arka", Vector3.BACK, Vector2.DOWN]]:
			hud.set_objective("Hedef: 45 m " + d[0], pl.global_position + pl.global_basis * (d[1] as Vector3) * 45.0)
			await get_tree().create_timer(0.7).timeout
			var e: Vector2 = mm._to_screen(mm._obj - mm._pos, 1.0) if mm._obj is Vector2 else Vector2.ZERO
			var ok: bool = mm.visible and e.normalized().dot(d[2]) > 0.95
			hata += 0 if ok else 1
			print("MINI %s v2=%s açı %d %s: haritada %s" % ["tamam" if ok else "HATA", MapView.v2, i, d[0], e.round()])
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/ajan/acikdunya/mini_%d_%s.jpg" % [i, d[0]], 0.9)
	print("MINI %s" % ("PASS" if hata == 0 else "FAIL"))
	get_tree().quit()
