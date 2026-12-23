extends RefCounted
## Deneme yükleyicisinin dosya okuyucusu (YALNIZ kanıt karesi): içe aktarılmamış glb, resim ve gölgelendiriciyi çalışma anında okur, dokuyu user:// altında saklar.
static var _b := {}


static func yuk(yol: String) -> Resource:
	if _b.has(yol):
		return _b[yol]
	var r: Resource = null
	match yol.get_extension():
		"glb":
			var g := GLTFDocument.new()
			var s := GLTFState.new()
			if g.append_from_file(yol, s) == OK:
				var k := g.generate_scene(s)
				for c in k.find_children("*", "", true, false):
					c.owner = k
				r = PackedScene.new()
				r.pack(k)
				k.free()
		"jpg", "png", "webp":
			r = doku(yol, not yol.get_file().contains("palet"), yol.get_file().contains("renk"))
		"gdshader":
			r = Shader.new()
			r.code = FileAccess.get_file_as_string(yol)
		_:
			r = load(yol)
	if r == null:
		push_error("YUK okunamadi " + yol)
	_b[yol] = r
	return r


static func doku(yol: String, mip: bool, sikis: bool) -> Texture2D:
	var ob := "user://s2_%s_%d_%s.res" % [yol.md5_text().left(8), FileAccess.get_modified_time(yol), yol.get_file().get_basename()]
	if not FileAccess.file_exists(ob):
		var i := Image.new()
		if i.load(yol) != OK:
			return null
		if mip:
			i.generate_mipmaps()
		if sikis:
			i.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_GENERIC)
		ResourceSaver.save(ImageTexture.create_from_image(i), ob)
	return load(ob)


## yatay × dikey dilimli atlas → Texture2DArray
static func dizi(yol: String, nx: int, ny: int, sikis: bool) -> Texture2DArray:
	var ob := "user://s2_%s_%d_dizi_%s.res" % [yol.md5_text().left(8), FileAccess.get_modified_time(yol), yol.get_file().get_basename()]
	if not FileAccess.file_exists(ob):
		var a := Image.new()
		a.load(yol)
		var w := a.get_width() / nx
		var h := a.get_height() / ny
		var L: Array[Image] = []
		for k in nx * ny:
			var d := a.get_region(Rect2i(k % nx * w, k / nx * h, w, h))
			d.generate_mipmaps()
			if sikis:
				d.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_GENERIC)
			L.append(d)
		var t := Texture2DArray.new()
		t.create_from_images(L)
		ResourceSaver.save(t, ob)
	return load(ob)


## Parça deposundaki yükleyici betiği (bitki3d.gd, ordugah3d.gd) kendi klasöründen okuyacak biçimde açar
static func betik(yol: String) -> GDScript:
	if _b.has(yol):
		return _b[yol]
	var d := yol.get_base_dir() + "/"
	var s := FileAccess.get_file_as_string(yol)
	var re := RegEx.create_from_string("const (\\w+) := preload\\(\"([^\"]+)\"\\)")
	s = re.sub(s, "static var $1: Resource = YUK_.yuk(\"" + d + "$2\")", true)
	re = RegEx.create_from_string("static func dizin\\(\\) -> String: return [^\\n]+")
	s = re.sub(s, "static func dizin() -> String: return \"" + d + "\"", true)
	re = RegEx.create_from_string("(?<![\\w.])load\\(")
	s = re.sub(s, "YUK_.yuk(", true)
	s = s.replace("ResourceLoader.exists(", "FileAccess.file_exists(")
	s = s.replace("extends RefCounted", "extends RefCounted\nconst YUK_ := preload(\"res://docs/_kanit_semt/s2/arac/yuk.gd\")")
	var g := GDScript.new()
	g.source_code = s
	if g.reload() != OK:
		push_error("YUK betik acilmadi " + yol)
	_b[yol] = g
	return g
