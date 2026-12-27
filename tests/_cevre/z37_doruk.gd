extends RefCounted
## 37o'nun yalnız doruğu: üç fıçı sökülmüş başlar; yüklenme → dövüş ve bitiriş → yedeğin gelişi, azabın vuruluşu → çekilme → yaralı.
## Önceki evreler kısa yoldan geçilir (oynanmaz); doruktan sonrası gerçek tuşlarla (fetih_oyna.gd senaryosu, kareler sırayla).
var o: Node
var ch: Node
var pl: Player


func k(o_: Node, ch_: Node, pl_: Player) -> void:
	o = o_
	ch = ch_
	pl = pl_
	var oyun: RefCounted = load("res://tests/_cevre/z37_insan.gd").new()
	oyun.o = o
	oyun.ch = ch
	oyun.pl = pl
	await o.evre("cymbal", 200.0)
	GameState.autotest = true      # oyuncu zile ve kalasa ışınlanır, sözler beklenmez
	await o.kadar(func() -> bool:
		if ch.phase == "march":
			ch.beats_done = ch.BEATS
		return ch.phase == "stockade", 90.0)
	print("FO DORUK evre=%s t=%.1f yer=%s" % [ch.phase, o.t, pl.global_position.snapped(Vector3.ONE * 0.1)])
	await o.kadar(func() -> bool: return ch.cam != null and ch.cam.active or ch._ilk_hal.size() > 0, 30.0)
	ch._sally_done = true      # ilk çıkış bu sınamanın işi değil
	await o.kadar(func() -> bool: return ch.cam.done, 30.0)      # kareyi bot çeker (çekilmemiş kare dövüşte görüşü daraltıyordu)
	GameState.autotest = false
	Engine.time_scale = 1.0
	pl._fov_to(1.0, 0.01)      # botun çektiği karede makine hiç kalkmaz, deklanşörün daralttığı görüş geri açılmıyor
	await o.bekle(1.5)
	print("FO KARE CEKILDI done=%s fov=%.0f" % [ch.cam.done, pl.camera.fov])
	ch._clear_hook()
	for i: int in [2, 1, 3]:
		if not ch._barrels[i].has_meta("down"):
			ch._topple(i)
			await o.bekle(1.2)
	await o.evre("yuklen", 30.0)
	o.film = 0.7
	var u := 0.0
	var vur := false
	while ch.phase == "yuklen" and u < 120.0:
		await o.get_tree().process_frame
		u += o.get_process_delta_time()
		var duel: bool = o.get_tree().get_first_node_in_group("active_duel") != null
		GameState.autotest = duel
		if ch._doruk:
			o.film = 0.3
			if not vur and ch.squad[3].has_meta("yarali"):
				vur = true
				var q: Vector3 = pl.camera.to_local(ch.squad[3].global_position + Vector3(0, 1.0, 0))      # kameradan: sağ +, yukarı +, ön -
				print("FO VURULDU t=%.1f gorunur=%s azap=%s oyuncu=%s kameradan=%s yan_aci=%.0f fov=%.0f ekran=%s giust=%s" % [o.t, ch.GozOnu.gorunur(pl, ch.squad[3]), ch.squad[3].global_position.snapped(Vector3.ONE * 0.1),
					pl.global_position.snapped(Vector3.ONE * 0.1), q.snapped(Vector3.ONE * 0.1), rad_to_deg(atan2(q.x, -q.z)), pl.camera.fov, pl.get_viewport().get_visible_rect().size, ch.GozOnu.gorunur(pl, ch.giust)])
				await o.kare("vuruldu")
			continue
		if not duel and not pl.frozen and not pl.is_down and ch._yukleniyor and pl.global_position.z > ch.BARREL_Z + 1.2:
			var g: Vector2 = ch._gecit()
			await o.git(ch.YamacIsareti.yer(pl.global_position, Vector3(g.x, ch._floor_y(g.x, ch.BARREL_Z - 0.2), ch.BARREL_Z - 0.2), Vector3(g.x, ch._floor_y(g.x, ch.BARREL_Z + 6.9), ch.BARREL_Z + 6.9), 2.2), 0.4, true, 0.5)
	GameState.autotest = false
	o.film = 0.5
	print("FO VURULDU oldu=%s" % vur)
	await oyun._cek_yarali()
