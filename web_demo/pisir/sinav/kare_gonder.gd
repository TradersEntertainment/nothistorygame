class_name KareGonder
extends RefCounted
## Oyunun içinden tam o anın karesini web_kare.sh'nin alıcısına yollar (yalnız 127.0.0.1; yalnız adres ?kare_al=<kapı> ile açıldıysa).
## (class_name KareGonder: yalniz dosyayi projene kopyala)
##   await KareGonder.cek(self, "atis1_isabet")      # C:/oyun/kare/web/<onad>_atis1_isabet.jpg
## Yayında zararsızdır: kare_al yoksa hiçbir şey yapmaz. Çekim kareyi bir an durdurur, hız ölçümüne karıştırma.

static var _kapi := -1


static func acik() -> bool:
	if not OS.has_feature("web"):
		return false
	if _kapi < 0:
		_kapi = int(str(JavaScriptBridge.eval("(new URLSearchParams(location.search).get('kare_al')||'0')", true)))
	return _kapi > 0


static func cek(dugum: Node, ad: String) -> void:
	if not acik():
		return
	await RenderingServer.frame_post_draw
	var im := dugum.get_viewport().get_texture().get_image()
	if im == null or im.is_empty():
		print("HATA kare bos ", ad)
		return
	im.convert(Image.FORMAT_RGB8)
	var b64 := Marshalls.raw_to_base64(im.save_jpg_to_buffer(0.9))
	JavaScriptBridge.eval("fetch('http://127.0.0.1:%d/kare?ad=%s',{method:'POST',body:Uint8Array.from(atob('%s'),c=>c.charCodeAt(0))}).catch(()=>{})" % [_kapi, ad.uri_encode(), b64], true)
