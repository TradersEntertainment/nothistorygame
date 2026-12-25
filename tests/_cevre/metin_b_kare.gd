extends Node
## Bölüm 7, Nihat uçuyor: Khora ve Pammakaristos işaretinin ve "bulundu" bildiriminin oyuncu gözünden karesi
var ch: Node
var pl: Player
const OUT := "C:/oyun/kare/ajan/metin_b/"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	TranslationServer.set_locale("tr")
	_git.call_deferred()


func _sabit(s: float, yer: Vector3, bak: Vector3) -> void:
	var t := 0.0
	while t < s:
		pl.frozen = false
		pl.velocity = Vector3.ZERO
		pl.powers._v = Vector3.ZERO
		pl.global_position = yer
		pl.face(bak)
		await get_tree().process_frame
		t += get_process_delta_time()


func _cek(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OUT + ad + ".jpg", 0.92)
	print("MKARE ", ad, " bildirim=", pl.powers._toast.text, " yazilar=", pl.powers._marks.filter(func(m): return m.visible).map(func(m): return m.text))


func _git() -> void:
	var t := 0.0
	while String(ch.phase) != "free" and t < 40.0:
		await get_tree().create_timer(0.5).timeout
		t += 0.5
	print("MKARE hazir %.1f sn phase=%s isaret=%d" % [t, ch.phase, pl.powers.landmarks.size()])
	pl.powers.set_flying(true)
	for lm: Dictionary in pl.powers.landmarks:
		if not String(lm.id).to_lower() in ["khora", "pammakaristos"]:
			continue
		var p: Vector3 = lm.pos
		var yon := Vector3(0.75, 0, 0.66)
		await _sabit(2.5, p + yon * (float(lm.r) + 45.0) + Vector3(0, 14.0, 0), p)
		await _cek("isaret_" + String(lm.id).to_lower())
		await _sabit(1.2, p + yon * (float(lm.r) - 6.0) + Vector3(0, 8.0, 0), p + Vector3(0, -8, 0))
		await _cek("bulundu_" + String(lm.id).to_lower())
		await _sabit(5.0, p + yon * (float(lm.r) + 45.0) + Vector3(0, 14.0, 0), p)
	print("MKARE BITTI")
	get_tree().quit()
