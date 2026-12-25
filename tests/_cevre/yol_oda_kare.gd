extends Node
## Çadırın içinin (yol_oda.gd) kareleri; hafif bir bölümün üstünde koşar:
##   bash arac/kapak_once.sh 5 --bekle=2 --kod='ch.get_tree().root.add_child(load("res://tests/_cevre/yol_oda_kare.gd").new())' --kodbekle=300
const ODA := preload("res://scripts/acikdunya/yol_oda.gd")
const T := preload("res://scripts/acikdunya/gok_takvimi.gd")
const YER := "C:/oyun/kare/ajan/yol_durak/"


func cek(o: Node, ad: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im: Image = o.sv.get_texture().get_image()
	im.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	im.save_jpg(YER + "o_%s.jpg" % ad, 0.92)
	print("YOLODA %s saat=%.2f centik=%.2f faz=%.2f" % [ad, o.saat_gecti, o._centik, o._faz])


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(200.0).timeout.connect(get_tree().quit)
	# Ordugâh: kuzey −X, kapı +Z'ye bakar
	var t0 := Time.get_ticks_msec()
	var o: Node = ODA.new()
	get_tree().root.add_child(o)
	o.kur({"bas": [T.gun(25, 5), 17.0], "son": [T.gun(27, 5), 21.5], "yon": PI, "kuzey": Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0))})
	print("YOLODA kurulum_ms=%d uzun=%.1f tut=%.1f hiz=%.1f safak=%s" % [Time.get_ticks_msec() - t0, o._uzun, o._tut, o._hiz, o._safak])
	o.basla()
	o.sv.size = Vector2i(1920, 1080)
	await get_tree().process_frame
	await cek(o, "0_ilk")
	var son := 0.0
	var n := 0
	var tm := 0.0
	while n < 60 and tm < 12.0:
		for i in 3:
			o.adim(0.05)
		tm += 0.15
		if o._faz < 1.5:
			await cek(o, "1_yatis%02d" % n)
			n += 1
		elif o.saat_gecti - son > 2.6 or tm > 6.0:
			son = o.saat_gecti
			await cek(o, "2_s%02d" % n)
			n += 1
		if tm > 6.5:
			o.sabah()
		if o.bitti():
			break
	print("YOLODA bitti sure=%.1f" % tm)
	get_tree().quit()
