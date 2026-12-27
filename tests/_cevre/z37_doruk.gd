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
	_olc_yuz()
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
	_olc_yan()
	await oyun._cek_yarali()
	print("FO KALAS_YAN en_yakin=%.2f kim=%s kare=%d · AZAP model=%s YARALI model=%s" % [en_yan[0], en_yan[1], en_yan[2],
		ch.squad[3].get_meta("gderi_model", "-"), ch.wounded.get_meta("gderi_model", "-")])


var en_yan := [99.0, "", 0]


## Kalasta kimse oyuncunun yanından (boşluktan) geçmez: yanındakinin orta çizgiden sapması ve oyuncuya en yakın hâli
func _olc_yan() -> void:
	while ch.phase == "cekil":
		await o.get_tree().process_frame
		var p := pl.global_position
		if p.z < ch.FAR_Z or p.z > ch.EDGE_Z:
			continue
		for k in o.get_tree().get_nodes_in_group("persons") + o.get_tree().get_nodes_in_group("soldiers"):
			if not (k is Node3D) or not k.visible or k == ch.squad[3] or absf(k.global_position.y - p.y) > 1.5:
				continue
			var d := Vector2(k.global_position.x - p.x, k.global_position.z - p.z).length()
			if d < en_yan[0]:
				en_yan[0] = d
				en_yan[1] = "%s x=%.2f" % [k.name, k.global_position.x - ch.PLANK_X]
			if d < 0.95:
				en_yan[2] += 1


## Çarpışmada kendi düellosunda olmayan kimse oyuncunun yüzüne yapışmaz: 1 m içinde, önünde geçen süre
func _olc_yuz() -> void:
	var sn := {}
	while ch.phase == "yuklen" and not ch._doruk:
		await o.get_tree().process_frame
		var ileri := -pl.camera.global_basis.z
		for k in ch._savunan + [ch._baltaci, ch.turgut] + ch.squad + ch._haulers:
			if not is_instance_valid(k) or not k.is_inside_tree() or not k.visible or k.get_parent() is Duelist:
				continue
			var v: Vector3 = (k.global_position - pl.global_position) * Vector3(1, 0, 1)
			if v.length() < 1.3 and v.dot(ileri) > 0.0:
				sn[k] = float(sn.get(k, 0.0)) + o.get_process_delta_time()
	var l: Array = []
	for k in sn:
		l.append("%s %s=%.1f" % ["savunan" if k is Person and k != ch.turgut else "bizden", (k.name as String).right(4), sn[k]])
	print("FO YUZE_YAKIN (sn) %s" % ", ".join(l))
