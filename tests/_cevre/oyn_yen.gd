extends Node
## Kaftanın kol kumaşını (kare/oyn/s/kaftan_yen.py çıktısı) ArrayMesh kaynağına çevirir. bassiz.sh ile koşar.


func _ready() -> void:
	for ad: String in ["sag", "sol"]:
		var f := FileAccess.open("C:/oyun/kare/oyn/s/yen_%s.bin" % ad, FileAccess.READ)
		var n := f.get_32()
		var m := f.get_32()
		var v := _v3(f.get_buffer(n * 12))
		var nn := _v3(f.get_buffer(n * 12))
		var uf := f.get_buffer(n * 8).to_float32_array()
		var uv := PackedVector2Array()
		for i in n:
			uv.append(Vector2(uf[i * 2], uf[i * 2 + 1]))
		var ar := []
		ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX] = v
		ar[Mesh.ARRAY_NORMAL] = nn
		ar[Mesh.ARRAY_TEX_UV] = uv
		ar[Mesh.ARRAY_INDEX] = f.get_buffer(m * 4).to_int32_array()
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		var yol := "C:/oyun/ot/scripts/player/kol_kaftan_yen%s.res" % ("" if ad == "sag" else "_sol")
		print("OYN YEN ", ad, " kose=", n, " ucgen=", m / 3, " kutu=", am.get_aabb(), " yaz=", ResourceSaver.save(am, yol, ResourceSaver.FLAG_COMPRESS))
	var im := Image.load_from_file("C:/oyun/kare/oyn/s/kol_kaftan_doku2.png")
	im.convert(Image.FORMAT_RGB8)
	im.generate_mipmaps()
	print("OYN DOKU sik=", im.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_SRGB), " bicim=", im.get_format(), " kayit=", ResourceSaver.save(ImageTexture.create_from_image(im), "C:/oyun/ot/scripts/player/kol_kaftan_doku.res", ResourceSaver.FLAG_COMPRESS))
	get_tree().quit()


func _v3(b: PackedByteArray) -> PackedVector3Array:
	var f := b.to_float32_array()
	var o := PackedVector3Array()
	for i in f.size() / 3:
		o.append(Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2]))
	return o
