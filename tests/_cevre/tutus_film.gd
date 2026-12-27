extends RefCounted
## Tutuş gözcüsü: bot bölümü gerçek hızda oynarken oyuncunun iki eli bir şey tuttuğu her anı kaydeder (oyuncunun gördüğü kare) ve çizilen
## her karede elin, tuttuğu yerden kaç mm uzakta olduğunu ölçer. Koşturan: kapak.sh … --senaryo=…/tutus_film.gd --film=<klasör>
## Elde iki elli tutuş yokken oyun HIZLI kat hızlanır, açık replik geçilir (film kuyrukta az yer tutsun); tutarken gerçek hızdadır.
## Günlük satırı: TUTUS <bölüm> tur=<n> r=<çubuk yarıçapı> sn=<süre> gec_ort=<mm> gec_en=<mm> kare=<n>


class Gozcu extends Node:
	var kl := ""
	var ara := 0.4
	var en_cok := 10
	var tur := 0
	var t := 0.0
	var son := 0.0
	var kare := 0
	var top := 0.0
	var en := 0.0
	var n := 0
	var tutuyor := false
	var r := 0.0
	var ek := ""
	const HIZLI := 4.0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		if kl != "":
			RenderingServer.frame_post_draw.connect(_bak)
		else:      # ekransız ölçüm (tutus_olc.tscn): çizim yok, kare sonunda bakılır
			process_priority = 4096

	## Eller boşken replikler "ilerle" ile geçilir (ses hızlanmaz, film konuşma boyu uzuyordu)
	var _basik := false
	var _son_bas := 0
	func _process(_d: float) -> void:
		if kl == "":
			_bak()
		var h: Node = get_tree().current_scene.get("hud") if get_tree().current_scene else null
		if not _basik and (tutuyor or h == null or not h.get("line_open") or Time.get_ticks_msec() - _son_bas < 250):
			return
		_basik = not _basik
		_son_bas = Time.get_ticks_msec()
		var e := InputEventAction.new()
		e.action = "advance"
		e.pressed = _basik
		Input.parse_input_event(e)

	func _bak() -> void:
		var p := get_tree().get_first_node_in_group("player") as Player
		if p == null or not is_instance_valid(p.camera) or get_tree().paused:
			return
		var iki := p._both_r != Vector3.INF and p._both_l != Vector3.INF
		if not iki or not p.camera.current:
			if tutuyor and t > 0.8:
				print("TUTUS tur=%d r=%.3f sn=%.1f gec_ort=%.1f gec_en=%.1f kare=%d %s" % [tur, r, t, top / maxi(n, 1) * 1000.0, en * 1000.0, kare, ek])
			tutuyor = false
			if Engine.time_scale >= 1.0 and Engine.time_scale < HIZLI:
				Engine.time_scale = HIZLI
			return
		if Engine.time_scale > 1.0:
			Engine.time_scale = 1.0
		var h: Node = p._both_target.get_ref() if p._both_target != null else null
		if not tutuyor:
			tutuyor = true
			tur += 1
			t = -get_process_delta_time()      # ilk kare 0. saniyedir (hızlı geçen karenin uzun süresi sayılıyordu)
			son = -ara
			kare = 0
			top = 0.0
			en = 0.0
			n = 0
			ek = "hedef=%s" % (h.name if h else "kamera")
		r = p._cubuk_r
		t += get_process_delta_time()
		var y: Array = p._hold_both_points()
		if y[1] == Vector3.INF:
			return
		var ham := h == null      # kürek gibi elini kendi koyan parça kutuya kırpılmamış yeri kullanır: ikisinden yakın olana bakılır
		var gl := minf(p.free_hand.position.distance_to(y[0]), p.free_hand.position.distance_to(p._both_l) if ham else INF)
		var gr := minf(p.hand.position.distance_to(y[1]), p.hand.position.distance_to(p._both_r) if ham else INF)
		var g := maxf(gl if p.free_hand.visible else 0.0, gr if p.hand.visible else 0.0)
		if t > 0.7:      # ilk 0,7 sn: el oraya gidiyor
			top += g
			en = maxf(en, g)
			n += 1
		if kl != "" and kare < en_cok and t - son >= ara:
			son = t
			kare += 1
			var im := get_viewport().get_texture().get_image()
			im.save_jpg(kl.path_join("t%02d_%02d_%04.1fs_g%02d.jpg" % [tur, kare, t, int(g * 1000.0)]), 0.9)


func kos(t: Node, _ch, _pl, _hud) -> void:
	GameState.pace = "--yavas" in OS.get_cmdline_user_args()      # konuşma ve ara sahneler hızlı: film kuyrukta kısa kalsın
	var k := Gozcu.new()
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--film="):
			k.kl = s.trim_prefix("--film=")
		if s.begins_with("--ara="):
			k.ara = float(s.trim_prefix("--ara="))
	DirAccess.make_dir_recursive_absolute(k.kl)
	t.get_tree().root.add_child(k)
	while is_instance_valid(k):
		await t.get_tree().create_timer(1.0, true, false, true).timeout
