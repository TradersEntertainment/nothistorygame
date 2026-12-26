extends RefCounted
## Söz, oyuncu konuşandan uzaklaşınca bekler (hud.soz_akisi "menzil"); ekranda hedef yoksa oyuncu neyi beklediğini bilmez.
## Söz sürdükçe izler: uzaklaşana hedefi gösterir, dönünce siler.
##   var bitti := [false]
##   Uzak.izle(hud, player, emperor, tr("UI_OBJ30_KONUS"), 9.0, func() -> bool: return not bitti[0])


static func izle(hud: Node, player: Node3D, kim: Node3D, yazi: String, menzil: float, surer: Callable) -> void:
	var uzak := false
	while is_instance_valid(player) and player.is_inside_tree() and is_instance_valid(kim) and bool(surer.call()):
		var d := player.global_position.distance_to(kim.global_position)
		if not uzak and d > menzil and str(hud.get("_hedef_ham")) == "":      # başka bir iş hedefini ezmez
			uzak = true
			hud.call("set_objective", yazi, kim, 2.0)
		elif uzak and d < menzil - 1.5:
			uzak = false
			_sil(hud, yazi)
		await player.get_tree().process_frame
	if uzak and is_instance_valid(hud) and hud.is_inside_tree():
		_sil(hud, yazi)


## Yalnız kendi yazdığını siler: söz bitince aynı karede yazılan sıradaki iş ("meşaleyi al") siliniyor, oyuncu hedefsiz kalıyordu
static func _sil(hud: Node, yazi: String) -> void:
	if str(hud.get("_hedef_ham")) == yazi:
		hud.call("set_objective", "")


## Oyuncu yer'e r metre yaklaşıp E'ye basana dek bekler, istemi gösterir (test: hemen döner)
static func e_bekle(hud: Node, player: Node3D, yer: Callable, r: float, istem: String) -> void:
	while is_instance_valid(player) and player.is_inside_tree() and not GameState.autotest:
		await player.get_tree().process_frame
		if player.get_tree().paused:
			continue
		var ara: Vector3 = (yer.call() as Vector3) - player.global_position
		var yakin := Vector2(ara.x, ara.z).length() < r and absf(ara.y) < 2.4
		hud.call("set_prompt", istem if yakin else "")
		if yakin and Input.is_action_just_pressed("interact"):
			break
	hud.call("set_prompt", "")
