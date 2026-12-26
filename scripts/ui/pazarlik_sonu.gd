extends RefCounted
## Pazarlık anlaşmayla bittiyse alışveriş dünyada görünür: Tolga para kesesini satıcının eline verir, satıcı malı teslim eder
## (şarap ve barut fıçısı oyuncunun yanına konur, gülle ve kürek elden verilir). Eskiden yalnız sayaç artıyordu.
## Sonucu bölümler GameState.flags["alinan"][satici] ile okur (ödenen akçe); 10G'de alınan şarap gemiye yüklenir, kaptan bekler.
##   load("res://scripts/ui/pazarlik_sonu.gd").yap(oyuncu, "wine", 22)

const Mutfak := preload("res://scripts/level/mutfak.gd")
const KISI := {"wine": "SPK_WINE", "double": "SPK_DOUBLE", "urban": "SPK_URBAN", "niko": "SPK_NIKO"}


static func yap(pl: Player, mal: String, fiyat: int) -> void:
	var a: Dictionary = GameState.flags.get("alinan", {})
	a[mal] = fiyat
	GameState.flags["alinan"] = a
	var sahne := pl.get_tree().current_scene as Node3D
	if sahne == null:
		sahne = pl.get_parent() as Node3D
	var hud := pl.get_tree().get_first_node_in_group("hud") as Hud
	if sahne == null or hud == null or Handover.instant():
		return
	var kisi := hud.find_speaker(KISI.get(mal, ""))
	if kisi == null or kisi.global_position.distance_to(pl.global_position) > 4.5:
		return
	var donuk := pl.frozen
	pl.frozen = true
	pl.face(kisi.global_position + Vector3(0, 1.4, 0))
	Audio.sfx("tea_stir", -12.0, 1.7)      # akçe şıkırtısı
	await Handover.pass_to(sahne, pl, kisi, _kese())
	if not is_instance_valid(pl) or not pl.is_inside_tree():
		return
	Audio.sfx("tea_stir", -14.0, 1.4)
	await Handover.wait(sahne, 0.5)
	if is_instance_valid(kisi):
		Handover.release(kisi)
	match mal:
		"wine", "double":
			_yere_koy(sahne, pl, 0.72 if mal == "wine" else 0.5)
		"urban":
			var g := Node3D.new()
			Mutfak.esya(g, "esya_gulle", Vector3(0, -0.055, 0), Vector3.ONE * 0.11)
			await Handover.take_from(sahne, pl, kisi, g, "gulle", 1.6)
		"niko":
			await Handover.take_from(sahne, pl, kisi, _kurek(), "kurek", 1.6)
	if is_instance_valid(pl) and not donuk:
		pl.frozen = false


static func _kese() -> Node3D:
	var n := Node3D.new()
	if Mutfak.esya(n, "esya_barut_torbasi", Vector3(0, -0.05, 0), Vector3(0.085, 0.1, 0.085), 0.0, {"ton": Color(0.62, 0.42, 0.28)}) == null:
		Props.ball(n, 0.045, Vector3.ZERO, Color("6a4428"), Vector3(1, 1.1, 1), 10)
	return n


static func _kurek() -> Node3D:
	var n := Node3D.new()
	Mutfak.direkler(n, [[Vector3(0, -0.5, 0), Vector3(0, 0.45, 0), 0.016]], Color("8a6644"), 3)
	Mutfak.kalaslar(n, [[Vector3(0.1, 0.34, 0.018), Vector3(0, 0.6, 0), Color("7a5836")]])
	return n


## Fıçı oyuncunun yanına, boş yere iner; ömrü bölüm kadardır ("alinan_mal" grubunda)
static func _yere_koy(sahne: Node3D, pl: Player, k: float) -> void:
	var b := pl.global_transform.basis
	var uz := pl.get_world_3d().direct_space_state
	var yer := pl.global_position + b.x * 0.95
	for d: Vector3 in [b.x * 0.95, -b.x * 0.95, b.x * 0.7 + b.z * 0.8, -b.x * 0.7 + b.z * 0.8, b.z * 1.1]:
		var p := pl.global_position + d
		var q := PhysicsRayQueryParameters3D.create(pl.global_position + Vector3(0, 0.45, 0), p + d.normalized() * 0.35 + Vector3(0, 0.45, 0), 1, [pl.get_rid()])
		if uz.intersect_ray(q).is_empty():
			yer = p
			break
	var n := Node3D.new()
	n.name = "AlinanMal"
	n.add_to_group("alinan_mal")
	sahne.add_child(n)
	n.global_position = yer + Vector3(0, 0.7, 0)
	Mutfak.fici(n, Vector3.ZERO, 30.0, k)
	var tw := n.create_tween()
	tw.tween_property(n, "global_position:y", yer.y, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(Audio.sfx.bind("land_thud", -10.0, 1.2))
