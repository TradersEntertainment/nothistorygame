extends RefCounted
## Bölüm filmi: bot bölümü GERÇEK HIZDA (PACE) oynarken oyuncunun gördüğü ekranı (arayüzüyle) düzenli aralıkla kaydeder ve
## hedefi, repliği, konumu yazar. Oynanışa puan verecek izleyiciler için. Koşturan: arac/izle.sh <bolum…>


class Kamera extends Node:
	var kl := ""
	var ara := 5.0
	var t := 0.0
	var son := -99.0
	var hedef := ""
	var n := 0
	var hud: Node
	var replik := ""
	var yer := Vector3.INF
	var yol := 0.0
	var f: FileAccess

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		f = FileAccess.open(kl.path_join("film.txt"), FileAccess.WRITE)

	func _satir(key: String) -> void:
		replik = key
		f.store_line("%6.1f  REPLIK %s: %s" % [t, key, tr(key).replace("\n", " ")])

	func _process(d: float) -> void:
		if get_tree().paused:
			return
		t += d
		var h := get_tree().get_first_node_in_group("hud")
		if h != hud:
			hud = h
			if h and h.has_signal("line_shown") and not h.is_connected("line_shown", _satir):
				h.connect("line_shown", _satir)
		var p := get_tree().get_first_node_in_group("player") as Node3D
		if p:
			if yer != Vector3.INF:
				var m := yer.distance_to(p.global_position)
				yol += m
				if m > 3.0:
					f.store_line("%6.1f  ISINLANMA %.1f m" % [t, m])
			yer = p.global_position
		var yeni := str(hud.get("_hedef_ham")) if hud and hud.get("_hedef_ham") != null else ""
		if yeni != hedef:
			hedef = yeni
			f.store_line("%6.1f  HEDEF %s" % [t, hedef.replace("\n", " ")])
			son = minf(son, t - ara + 0.7)
		if t - son >= ara:
			son = t
			_cek()

	func _cek() -> void:
		await RenderingServer.frame_post_draw
		var g := get_viewport().get_texture().get_image()
		g.resize(960, 540, Image.INTERPOLATE_BILINEAR)
		n += 1
		g.save_jpg(kl.path_join("%04d_%04ds.jpg" % [n, int(t)]), 0.86)
		f.store_line("%6.1f  KARE %04d yer=(%.0f, %.1f, %.0f) yol=%.0f" % [t, n, yer.x, yer.y, yer.z, yol])
		f.flush()


func kos(t: Node, _ch, _pl, _hud) -> void:
	var kl := "C:/oyun/kare/film/x"
	var ara := 5.0
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--film="):
			kl = s.trim_prefix("--film=")
		if s.begins_with("--ara="):
			ara = float(s.trim_prefix("--ara="))
	var k := Kamera.new()
	k.kl = kl
	k.ara = ara
	t.get_tree().root.add_child(k)
	while is_instance_valid(k):
		await t.get_tree().create_timer(1.0, true, false, true).timeout
