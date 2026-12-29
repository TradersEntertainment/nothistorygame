class_name Malzeme
extends RefCounted
## ORTAK MALZEMELER: bütün katı şeyler golge/dunya.gdshader kullanır (tarayıcıda her ayrı kod ayrı derlenir; en çok 10 kod).

const DUNYA := preload("res://golge/dunya.gdshader")
static var _bellek := {}


## Yapılan ağlar (köşe rengi 0,5 = dokunun kendisi)
static func dunya(doku: String, ton := Color.WHITE, kat := 2.0, doygun := 1.0) -> ShaderMaterial:
	var ad := "%s|%s|%s|%s" % [doku, ton.to_html(), kat, doygun]
	if not _bellek.has(ad):
		_bellek[ad] = _yap(load(doku), ton, kat, doygun)
	return _bellek[ad]


static func _yap(t: Texture2D, ton: Color, kat: float, doygun: float, ten := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = DUNYA
	m.set_shader_parameter("doku", t)
	m.set_shader_parameter("ton", Vector3(ton.r, ton.g, ton.b) * kat)
	m.set_shader_parameter("doygun", doygun)
	m.set_shader_parameter("ten", ten)
	return m


static var _bz: ImageTexture
static func _beyaz() -> Texture2D:
	if _bz == null:
		var i := Image.create(4, 4, false, Image.FORMAT_RGB8)
		i.fill(Color.WHITE)
		_bz = ImageTexture.create_from_image(i)
	return _bz


## Dokusuz düz renk (yine ortak kod)
static func duz(r: Color) -> ShaderMaterial:
	return _yap(_beyaz(), r, 1.0, 1.0)


## Oyundan gelen modelin malzemesini ortak malzemeye çevirir (dokusu aynen kalır)
static func giydir(kok: Node, ton := Color.WHITE, doygun := 1.0, golge := true, ten := 0.0) -> Array[MeshInstance3D]:
	var son: Array[MeshInstance3D] = []
	for mi: MeshInstance3D in kok.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		son.append(mi)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			var b := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if b != null:      # dokusuz malzeme de ortak koda geçer: beyaz doku × kendi rengi
				var dk: Texture2D = b.albedo_texture if b.albedo_texture else _beyaz()
				var r := ton if b.albedo_texture else ton * b.albedo_color
				var ad := "m|%d|%s|%s|%s" % [dk.get_instance_id(), r.to_html(), doygun, ten]
				if not _bellek.has(ad):
					_bellek[ad] = _yap(dk, r, 1.0, doygun, ten)
				mi.set_surface_override_material(i, _bellek[ad])
	return son


## esya/<ad>.glb: boy verilen eksene göre ölçeklenmiş, malzemesi ortak bir düğüm
static func esya(ad: String, olcek: Vector3, ton := Color.WHITE, golge := true) -> Node3D:
	var n := (load("res://esya/%s.glb" % ad) as PackedScene).instantiate() as Node3D
	giydir(n, ton, 1.0, golge)
	var kok := Node3D.new()
	kok.name = ad
	n.scale = olcek
	kok.add_child(n)
	return kok


## Aynı eşyadan çok sayıda: tek çizim
static func coklu(ad: String, yerler: Array[Transform3D], ton := Color.WHITE, golge := false, renkler: Array[Color] = [], doygun := 1.0) -> MultiMeshInstance3D:
	var n := (load("res://esya/%s.glb" % ad) as PackedScene).instantiate() as Node3D
	var mi := giydir(n, ton, doygun)[0]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not renkler.is_empty()
	mm.mesh = mi.mesh
	mm.instance_count = yerler.size()
	for i in yerler.size():
		mm.set_instance_transform(i, yerler[i])
		if mm.use_colors:
			mm.set_instance_color(i, renkler[i])
	var r := MultiMeshInstance3D.new()
	r.multimesh = mm
	r.material_override = mi.get_surface_override_material(0)
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.free()
	return r
