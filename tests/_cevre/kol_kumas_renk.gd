extends Node
## KOL KUMAŞI RENGİ: oyuncunun kendi gözünden görünen kolun kumaşını, dışarıdan görünen giysinin ölçülmüş rengine uydurur.
## Kur: bassiz.sh res://tests/_cevre/kol_kumas_renk.tscn --res=res://scripts/player/x.res --oran=0.9,0.8,0.7 --out=D:/…/x.res
## --kaynak=D:/…/x.png: renk çarpmak yerine hazır resmi aynı biçimle .res yapar (oran=1,1,1 ile)
## Ayar: oran = kanal başına doğrusal ışık çarpanı (giysi ÷ kol); --tur=koyu (ten dışındaki her şey) ya da kirmizi (kızıl kumaş, sırma kalır)


func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var k := s.trim_prefix("--").split("=", true, 1)
		a[k[0]] = k[1] if k.size() > 1 else "1"
	var t: Texture2D = load(a["res"])
	var im := t.get_image()
	if a.has("kaynak"):      # hazır boyanmış resim: biçim ve küçük boylar --res dokusununki
		im = Image.load_from_file(a["kaynak"])
	var f := t.get_image().get_format()
	var mip := t.get_image().has_mipmaps()
	if im.is_compressed():
		im.decompress()
	im.clear_mipmaps()
	im.convert(Image.FORMAT_RGB8)
	var o := (a["oran"] as String).split_floats(",")
	var d := im.get_data()
	var tablo: Array[PackedByteArray] = []
	for c in 3:
		var pb := PackedByteArray()
		for v in 256:
			pb.append(clampi(roundi(Color((Color(v / 255.0, 0, 0).srgb_to_linear().r * o[c]), 0, 0).linear_to_srgb().r * 255.0), 0, 255))
		tablo.append(pb)
	var n := 0
	for i in range(0, d.size(), 3):
		var r := d[i]
		var g := d[i + 1]
		var b := d[i + 2]
		var k := 0.0
		if a.get("tur", "koyu") == "kirmizi":
			k = smoothstep(1.5, 1.9, float(r) / maxf(g, 1.0))
		else:
			k = 1.0 - smoothstep(14.0, 30.0, float(r - b))
		if k <= 0.0:
			continue
		n += 1
		d[i] = roundi(lerpf(r, tablo[0][r], k))
		d[i + 1] = roundi(lerpf(g, tablo[1][g], k))
		d[i + 2] = roundi(lerpf(b, tablo[2][b], k))
	var y := Image.create_from_data(im.get_width(), im.get_height(), false, Image.FORMAT_RGB8, d)
	if a.get("png", "1") != "1":      # --png=D:/…/x.png
		y.save_png(a["png"])
	if mip:
		y.generate_mipmaps()
	var e := 0
	if f == Image.FORMAT_DXT1 or f == Image.FORMAT_DXT5:
		e = y.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_SRGB)
	elif f == Image.FORMAT_BPTC_RGBA:
		e = y.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_SRGB)
	print("KOLKUMAS piksel=%d/%d bicim=%d->%d sikistirma=%d" % [n, d.size() / 3, f, y.get_format(), e])
	if y.get_format() == f:
		print("KOLKUMAS kayit=", ResourceSaver.save(ImageTexture.create_from_image(y), a["out"], ResourceSaver.FLAG_COMPRESS))
	get_tree().quit()
