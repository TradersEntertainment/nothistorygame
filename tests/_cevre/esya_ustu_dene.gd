extends Node3D
## Oyuncu yerdeki canlı eşyanın (leblebi, testi, fıçı) üstünden yürüyünce havaya fırlıyor mu: gerçek oyuncu, gerçek EsyaFizik gövdesi
var pl: Player


func _ready() -> void:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var k := BoxShape3D.new()
	k.size = Vector3(400, 1, 400)
	s.shape = k
	s.position.y = -0.5
	b.add_child(s)
	add_child(b)
	pl = Player.new()
	add_child(pl)
	pl.global_position = Vector3(0, 0.05, 0)
	for i in 10:
		await get_tree().physics_frame
	var hata := 0
	for tur: String in ["tane", "testi", "gulle", "fici"]:
		var tepe := 0.0
		var ucan := 0
		var sayi: int = {"tane": 10, "fici": 30}.get(tur, 5)
		for n in sayi:
			pl.global_position = Vector3(n * 6.0, 0.05, 0)
			pl.velocity = Vector3.ZERO
			pl.rotation = Vector3.ZERO
			await get_tree().physics_frame
			await get_tree().physics_frame
			for i in (7 if tur == "tane" else 1):
				_birak(tur)
			Input.action_press("move_forward")
			if n % 2 == 1:
				Input.action_press("sprint")
			var u := 0.0
			var en := 0.0
			while u < 2.6:
				await get_tree().physics_frame
				u += get_physics_process_delta_time()
				en = maxf(en, pl.global_position.y)
			Input.action_release("move_forward")
			Input.action_release("sprint")
			tepe = maxf(tepe, en)
			ucan += int(en > 1.2)
		print("ESYA %s tepe=%.2f ucan=%d/%d" % [tur, tepe, ucan, sayi])
		hata += ucan
	print("ESYA BITTI hata=%d" % hata)
	get_tree().quit()


func _birak(tur: String) -> void:
	var r: float = {"tane": 0.018, "testi": 0.14, "gulle": 0.12, "fici": 0.3}[tur]
	var c := Props.ball(self, r, Vector3.ZERO, Color("e2b85a"), Vector3.ONE, 5)
	c.global_position = pl.global_position + Vector3(0.05, 1.45 if tur == "tane" else 0.6, -0.5 if tur == "tane" else -1.4)
	var to := pl.global_position + Vector3(randf_range(-0.35, 0.35), 0.02, -1.6 + randf_range(-0.35, 0.35))
	var v := (to - c.global_position) / 0.4 + Vector3.UP * 4.9 * 0.4 if tur == "tane" else Vector3(0, 0, -0.8)
	if not EsyaFizik.dusur(c, tur, v, Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))):
		print("ESYA dusmedi ", tur)
	get_tree().create_timer(6.0).timeout.connect(c.queue_free)
