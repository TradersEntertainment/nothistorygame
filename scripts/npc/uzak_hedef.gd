extends RefCounted
## Söz, oyuncu konuşandan uzaklaşınca bekler (hud.soz_akisi "menzil"); ekranda hedef yoksa oyuncu neyi beklediğini bilmez.
## Söz sürdükçe izler: uzaklaşana hedefi gösterir, dönünce siler.
##   var bitti := [false]
##   Uzak.izle(hud, player, emperor, tr("UI_OBJ30_KONUS"), 9.0, func() -> bool: return not bitti[0])


static func izle(hud: Node, player: Node3D, kim: Node3D, yazi: String, menzil: float, surer: Callable) -> void:
	var uzak := false
	while is_instance_valid(player) and player.is_inside_tree() and is_instance_valid(kim) and bool(surer.call()):
		var d := player.global_position.distance_to(kim.global_position)
		if not uzak and d > menzil:
			uzak = true
			hud.call("set_objective", yazi, kim, 2.0)
		elif uzak and d < menzil - 1.5:
			uzak = false
			hud.call("set_objective", "")
		await player.get_tree().process_frame
	if uzak and is_instance_valid(hud) and hud.is_inside_tree():
		hud.call("set_objective", "")
