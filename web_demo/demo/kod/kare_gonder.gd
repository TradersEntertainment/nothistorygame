class_name KareGonder
extends RefCounted
## Oyunun içinden tam o anın karesini web_kare.sh'nin alıcısına yollar (yalnız 127.0.0.1; yalnız adres ?kare_al=<kapı> ile açıldıysa).
## (class_name KareGonder: yalniz dosyayi projene kopyala)
##   await KareGonder.cek(self, "atis1_isabet")      # C:/oyun/kare/web/<onad>_atis1_isabet.jpg
## Yayında zararsızdır: kare_al yoksa hiçbir şey yapmaz. Çekim kareyi bir an durdurur, hız ölçümüne karıştırma.

static var _kapi := -1


static var _klasor := ""      # tarayıcı dışı deneme: "-- kare_yaz=C:/…/onad" verilirse kareler o ön adla diske yazılır


static func acik() -> bool:
	if not OS.has_feature("web"):
		if _klasor == "":
			_klasor = "-"
			for a in OS.get_cmdline_user_args():
				if a.begins_with("kare_yaz="):
					_klasor = a.substr(9)
		return _klasor != "-"
	if _kapi < 0:
		_kapi = int(str(JavaScriptBridge.eval("(new URLSearchParams(location.search).get('kare_al')||'0')", true)))
	return _kapi > 0


static func cek(dugum: Node, ad: String) -> void:
	if not acik():
		return
	await RenderingServer.frame_post_draw
	if Demo.o.kopru.param("dokum") == "kisi":
		print("OLC KARE ", ad, " ucgen=", int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		Olcer.kisiler(Demo.o.saha)
	if Demo.o.kopru.param("dokum") == "set":
		var g: DirectionalLight3D = Demo.o.saha.gunes
		var kk := dugum.get_viewport().get_camera_3d()
		print("OLC KARE ", ad, " ucgen=", int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), " golge=", g.directional_shadow_max_distance, " ", g.directional_shadow_split_1, " ", g.directional_shadow_mode, " ", g.rotation, " kam=", kk.global_transform, " ", kk.fov, " ", kk.far)
		Olcer.aglar(Demo.o)
	var im := dugum.get_viewport().get_texture().get_image()
	if im == null or im.is_empty():
		print("HATA kare bos ", ad)
		return
	im.convert(Image.FORMAT_RGB8)
	if not OS.has_feature("web"):
		im.save_jpg("%s%s.jpg" % [_klasor, ad], 0.9)
		return
	var b64 := Marshalls.raw_to_base64(im.save_jpg_to_buffer(0.9))
	JavaScriptBridge.eval("fetch('http://127.0.0.1:%d/kare?ad=%s',{method:'POST',body:Uint8Array.from(atob('%s'),c=>c.charCodeAt(0))}).catch(()=>{})" % [_kapi, ad.uri_encode(), b64], true)


## ?seri=kosu:9:12:0.1  adım başladıktan 9 sn sonra 0,1 sn arayla 12 ardışık kare (seri_00 …): harekete bakmak için
static func seri(d: Demo, adim: String) -> void:
	for q in d.kopru.param("seri").split(",", false):
		var a := q.split(":")
		if a.size() < 4 or a[0] != adim or not acik():
			continue
		await d.bekle_gercek(float(a[1]))
		for i in int(a[2]):
			cek(d, "seri_%s_%02d" % [adim, i])
			await d.bekle_gercek(float(a[3]))
