extends RefCounted
## Yürürken süren konuşma: söz akarken oyuncu serbesttir. Konuşanın yanından `menzil`den çok uzaklaşırsa sıradaki söz onu
## bekler, dönünce kaldığı yerden sürer; satır kaybolmaz, sıra ve ses aynı kalır. Işınlanan test botunda beklenmez.
## satirlar: [["SPK_X", "ANAHTAR"], ...]; araya konan Callable o an çalışır (bakış, jest)


## İşin gövdesini örten başka etkileşim kutularını kapatır (Asır'ın kutusu tezgâhtaki şapkayı içine alıyor, bakış hep ona
## takılıyordu). Dönen listeyi iş bitince `ac`a ver.
static func yalniz_bu(govde: StaticBody3D, menzil := 2.4) -> Array:
	var kapali: Array = []
	for n in govde.get_tree().get_nodes_in_group("interact_govde"):
		var b := n as CollisionObject3D
		if b != null and b != govde and b.collision_layer != 0 and b.global_position.distance_to(govde.global_position) < menzil:
			kapali.append([b, b.collision_layer])
			b.collision_layer = 0
	return kapali


static func ac(kapali: Array) -> void:
	for k: Array in kapali:
		if is_instance_valid(k[0]):
			(k[0] as CollisionObject3D).collision_layer = k[1]


static func oyna(hud: Hud, player: Player, satirlar: Array, yaninda: Node3D = null, menzil := 8.0) -> void:
	player.frozen = false
	for s: Variant in satirlar:
		if s is Callable:
			(s as Callable).call()
			continue
		while yaninda != null and not GameState.autotest and is_instance_valid(yaninda) and is_instance_valid(player) \
				and player.global_position.distance_to(yaninda.global_position) > menzil:
			await hud.get_tree().process_frame
		await hud.say_chain([s])
