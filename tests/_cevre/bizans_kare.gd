extends Node3D
## F2 kare aracı (Bizans sarayı). Bölümü OYUNDAKİ gibi kurar (kişiler, muhafızlar, yürüyenler yerinde), arayüzü kapatır, sabit kameradan çeker.
##   godot --path . --rendering-driver opengl3 --resolution 1600x900 --fixed-fps 30 res://tests/_cevre/bizans_kare.tscn -- \
##     --out=/klasör [--sec=sahip,huzur,…] [--on=ek]        kareler BOLUM tablosundan
##   --kam="x,y,z;x,y,z;fov" --bolum=23 --ad=dene            serbest kamera (y dönüşü tablodaki gibi hedefle)
##   --ogren=1                                                kameranın önündeki görünür ağları da döker
## Satır: BIZKARE <ad> cizim= ucgen= · %5 / ortanca / %75 / %99 parlaklık (doğrusal)
## Kare aynı tohum ve sabit adımla çekilir: iki koşuda kişiler aynı yerdedir.
const E := Vector3(-27, 0, -14)
## ad: [bölüm sahnesi, bekleme (oyun sn), göz, hedef, fov, en, boy]
const KARE := {
	"sahip": ["23", 6.5, Vector3(-22.35, 1.613, -14.4), Vector3(-28.99, 1.434, -9.9), 73.0, 1836, 1034],
	"huzur": ["23", 6.5, Vector3(-22.6, 1.62, -14), Vector3(-31, 1.4, -14), 72.0, 1600, 900],
	"huzur_yan": ["23", 6.5, Vector3(-24, 1.62, -19), Vector3(-30, 2, -13), 72.0, 1600, 900],
	"elcilik": ["23", 6.5, Vector3(-21.4, 1.62, -14.3), Vector3(-29.6, 1.5, -14), 72.0, 1600, 900],
	"huzur_gece": ["10h", 3.0, Vector3(-21.4, 1.62, -14.3), Vector3(-30.05, 1.92, -9.0), 72.0, 1600, 900],
	"arsiv": ["10a", 3.0, Vector3(0.8, 1.62, 1), Vector3(0.6, 3, -10.6), 72.0, 1600, 900],
	"arsiv_giris": ["10a", 3.0, Vector3(0.8, 1.62, 1), Vector3(-0.2, 1.5, 9), 72.0, 1600, 900],
	"kancilarya": ["6", 3.0, Vector3(0, 1.62, -31.2), Vector3(12, 1.6, -33), 72.0, 1600, 900],
	"theodoros": ["6", 3.0, Vector3(11.6, 1.62, -36.8), Vector3(12, 1.3, -38.8), 72.0, 1600, 900],
	"zindan": ["6", 3.0, Vector3(-19.4, 1.62, -26), Vector3(-15.8, 1.5, -26), 72.0, 1600, 900],
	"konsey": ["6", 3.0, Vector3(-20.6, 1.62, -17.2), Vector3(-24.4, 0.9, -20.6), 72.0, 1600, 900],
	# KARAR 12: kapalı taht salonu
	"s_kapidan": ["23", 6.5, Vector3(-16.0, 1.62, -14), Vector3(-31, 2.3, -14), 72.0, 1600, 900],
	"s_tahttan": ["23", 6.5, Vector3(-28.4, 1.95, -14), Vector3(-15.5, 1.9, -14), 72.0, 1600, 900],
	"s_tavan": ["23", 6.5, Vector3(-20, 1.62, -12.8), Vector3(-28, 6.24, -14), 72.0, 1600, 900],
	"s_yan": ["23", 6.5, Vector3(-17.6, 1.62, -20.0), Vector3(-31, 1.9, -20.2), 72.0, 1600, 900],
	"s_sokak": ["23", 6.5, Vector3(-3.0, 1.62, -11.5), Vector3(-15.5, 3.8, -14), 72.0, 1600, 900],
	"s_esik": ["23", 6.5, Vector3(-10.6, 1.62, -14), Vector3(-21, 1.9, -14), 72.0, 1600, 900],
	"s_ust": ["23", 6.5, Vector3(2, 22, 4), Vector3(-23.5, 3, -14), 50.0, 1600, 900],
	"s_gece": ["10h", 3.0, Vector3(-16.4, 1.62, -14), Vector3(-31, 2.3, -14), 72.0, 1600, 900],
}
var arg := {}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		arg[kv[0]] = kv[1] if kv.size() == 2 else "1"
	_calis.call_deferred()


static func _v(s: String) -> Vector3:
	var p := s.split_floats(",")
	return Vector3(p[0], p[1], p[2])


func _calis() -> void:
	var is_ := {}
	if arg.has("kam"):
		var k: PackedStringArray = String(arg["kam"]).split(";")
		is_[String(arg.get("ad", "serbest"))] = [String(arg.get("bolum", "23")), float(arg.get("bekle", "6.5")), _v(k[0]), _v(k[1]), float(k[2]) if k.size() > 2 else 72.0, int(arg.get("en", "1600")), int(arg.get("boy", "900"))]
	else:
		# "s_don": salonun ortasında kendi çevresinde dönüş, sekiz kare, 10° yukarı (duvar–tavan aralığı görünsün)
		for ad in String(arg.get("sec", "sahip")).replace("s_don", "s_d0,s_d1,s_d2,s_d3,s_d4,s_d5,s_d6,s_d7").split(",", false):
			if ad.begins_with("s_d") and ad.length() == 4:
				var yon := Vector3.LEFT.rotated(Vector3.UP, -int(ad[3]) * PI / 4.0)
				var goz := Vector3(-22.5, 1.62, -13.2)
				is_[ad] = [String(arg.get("bolum", "23")), float(arg.get("bekle", "6.5")), goz, goz + yon * 10.0 + Vector3(0, 1.76, 0), 80.0, 1600, 900]
				continue
			is_[ad] = (KARE[ad] as Array).duplicate()
			if arg.has("bolum"):
				is_[ad][0] = arg["bolum"]
				is_[ad][1] = float(arg.get("bekle", "0.2"))
	DirAccess.make_dir_recursive_absolute(String(arg["out"]))
	var bolum := ""
	var sahne: Node
	var cam: Camera3D
	for ad: String in is_:
		var k: Array = is_[ad]
		if bolum != k[0]:
			if sahne != null:
				sahne.queue_free()
				await get_tree().process_frame
			bolum = k[0]
			RenderingServer.render_loop_enabled = false
			seed(1453)
			var t0 := Time.get_ticks_msec()
			if bolum.begins_with("v"):                     # hızlı bakış: v (gündüz), vgece, vaksam
				sahne = load("res://tests/_cevre/bizans_vitrin.gd").new()
				sahne.saat = bolum.trim_prefix("v") if bolum != "v" else "gunduz"
			else:
				sahne = load("res://scenes/chapter%s.tscn" % bolum).instantiate()
			add_child(sahne)
			var t := 0.0
			while t < float(k[1]):
				await get_tree().process_frame
				t += get_process_delta_time()
			print("BIZKARE kurulum bolum=%s ms=%d" % [bolum, Time.get_ticks_msec() - t0])
			for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
				(n as CanvasLayer).visible = false
			for n in sahne.find_children("*", "Player", true, false):
				(n as Node3D).visible = false
				n.set("frozen", true)
			cam = Camera3D.new()
			cam.near = 0.05
			cam.far = 4000.0
			sahne.add_child(cam)
		get_window().size = Vector2i(k[5], k[6])
		cam.fov = k[4]
		var g: Vector3 = k[2]
		cam.look_at_from_position(g, k[3], Vector3.UP)
		cam.make_current()
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.save_jpg(String(arg["out"]).path_join(String(arg.get("on", "")) + ad + ".jpg"), 0.92)
		print("BIZKARE %s cizim=%d ucgen=%d %s" % [ad, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), _yuzde(im)])
	get_tree().quit()


## Parlaklık yüzdelikleri (doğrusal ışınım, 0–1)
static func _yuzde(im: Image) -> String:
	var k := im.duplicate() as Image
	k.resize(320, 180, Image.INTERPOLATE_BILINEAR)
	var l: PackedFloat32Array = []
	for y in 180:
		for x in 320:
			var c := k.get_pixel(x, y).srgb_to_linear()
			l.append(0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b)
	l.sort()
	return "%%5=%.4f ort=%.3f %%75=%.3f %%99=%.3f" % [l[int(l.size() * 0.05)], l[l.size() / 2], l[int(l.size() * 0.75)], l[int(l.size() * 0.99)]]
