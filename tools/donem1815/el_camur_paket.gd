extends SceneTree
## el_camur.py'nin çıktısını oyunun okuduğu dosyaya çevirir (iki kanallı sıkışık doku; R sağ el, G sol el).
##   cd C:/oyun/otk; Godot --headless --path . -s C:/oyun/ot/tools/donem1815/el_camur_paket.gd
## Ayar: KAYNAK ve HEDEF
const KAYNAK := "C:/oyun/log/kolbak/cikti/el_camur.png"
const HEDEF := "C:/oyun/ot/scripts/level/el_camur.res"

func _init() -> void:
	var im := Image.load_from_file(KAYNAK)
	im.convert(Image.FORMAT_RG8)
	im.generate_mipmaps()
	print("sik=", im.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_GENERIC, Image.ASTC_FORMAT_4x4), " bicim=", im.get_format(), " en=", im.get_width())
	print("kayit=", ResourceSaver.save(ImageTexture.create_from_image(im), HEDEF, ResourceSaver.FLAG_COMPRESS))
	quit()
