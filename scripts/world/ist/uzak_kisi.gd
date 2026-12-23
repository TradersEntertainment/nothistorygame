extends RefCounted
## Uzaktaki kalabalık (18B). İki kusur vardı: (1) pişmiş kişi ağının uzak kademeleri doku koordinatı olmadan sadeleşir, çok
## parçalı atlasta üçgenler başka parçanın rengini alır (beyaz börk uzakta kızarırdı); (2) 150 m ötesinde ilkel oyuncak asker
## çizilirdi. Burada aynı kişi modelinin rengi dokudan köşelere işlenir, ağ da kendi kademeleriyle ufka kadar kullanılır.
## Model, duruş, yer ve sayı aynı. Kopya ağdır: Crowd'un önbelleği ve öbür bölümler değişmez.

const PISIR := preload("res://scripts/npc/g_deri_pisir.gd")
const YAKIN := 45.0        # bundan yakını dokulu kalır
const UFUK := 420.0
const TABAN := 15000       # taban kademesi en çok bu kadar dizin (5 bin üçgen)

## Ordugâhın sivil kalabalığına ("side": "C") kadro modeli atanmamıştı (eski bebek ve oyuncak ikiz): oyunun hazır Osmanlı tipleri
const SIVIL := ["osm_isci", "osm_esnaf", "osm_deveci", "osm_kalpak"]

static var _ag := {}
static var _doku := {}
static var _mal: StandardMaterial3D


static func malzeme() -> StandardMaterial3D:
	if _mal == null:
		_mal = StandardMaterial3D.new()
		_mal.vertex_color_use_as_albedo = true
		_mal.vertex_color_is_srgb = true
		_mal.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		_mal.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_mal.roughness = 1.0
		_mal.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mal.disable_receive_shadows = true
		_mal.grow = true
		_mal.grow_amount = 0.012      # mızrak sapı bir pikselin altında kesik çizgiye dönüyordu
	return _mal


## Pişmiş kişi ağının köşe renkli, dokusuz kopyası. `giysi` verilirse boynun altındaki, ten olmayan köşeler o renge döner (ışığı, kıvrımı dokudan kalır);
## yüz, el ve başlık kendi renginde: örnek rengiyle çarpınca adam baştan ayağa tek ton oluyordu.
static func ag(m: ArrayMesh, giysi := Color(0, 0, 0, 0), boyun := -INF) -> ArrayMesh:      # boyun: metre; verilmezse alından bulunur (mızrak sapı ten renginde: ayaktaki silahlıda elden verilir)
	var id := "%d%s" % [m.get_instance_id(), giysi.to_html() if giysi.a > 0.0 else ""]
	if _ag.has(id):
		return _ag[id]
	var arr := m.surface_get_arrays(0)
	var V: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var N: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var C: PackedColorArray = arr[Mesh.ARRAY_COLOR] if arr[Mesh.ARRAY_COLOR] != null else PackedColorArray()
	var U: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var taban: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var kademe := {}
	# [kenar boyu, dizin baytları, kenar boyu, …]; RenderingServer.mesh_get_surface kademeleri bozuk döndürür (4.4)
	var lods: Array = ((m.get("_surfaces") as Array)[0] as Dictionary).get("lods", [])
	for l in range(0, lods.size() - 1, 2):
		var b: PackedByteArray = lods[l + 1]
		var ix := PackedInt32Array()
		if V.size() <= 65536:
			ix.resize(b.size() / 2)
			for i in ix.size():
				ix[i] = b.decode_u16(i * 2)
		else:
			ix = b.to_int32_array()
		kademe[float(lods[l])] = ix
	var sira := kademe.keys()
	sira.sort()
	for k: float in sira:      # inceden kabaya: sınıra sığan ilk kademe taban olur
		if taban.size() > TABAN:
			taban = kademe[k]
	for k: float in sira:
		if (kademe[k] as PackedInt32Array).size() >= taban.size():
			kademe.erase(k)
	var ad := str(m.get_meta("gderi"))
	if not _doku.has(ad):
		var im: Image = ((PISIR.malzeme(ad) as StandardMaterial3D).albedo_texture as Texture2D).get_image().duplicate()
		if im.is_compressed():
			im.decompress()
		im.clear_mipmaps()
		im.convert(Image.FORMAT_RGB8)
		im.shrink_x2()
		_doku[ad] = [im.get_data(), im.get_width(), im.get_height()]
	var d: PackedByteArray = _doku[ad][0]
	var w: int = _doku[ad][1]
	var h: int = _doku[ad][2]
	var yeni := PackedInt32Array()
	yeni.resize(V.size())
	yeni.fill(-1)
	var v2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var c2 := PackedColorArray()
	for i in taban:
		if yeni[i] >= 0:
			continue
		yeni[i] = v2.size()
		v2.append(V[i])
		n2.append(N[i])
		var o := (clampi(int(U[i].y * h), 0, h - 1) * w + clampi(int(U[i].x * w), 0, w - 1)) * 3
		var c := C[i] if not C.is_empty() else Color.WHITE
		c2.append(Color(d[o] / 255.0 * c.r, d[o + 1] / 255.0 * c.g, d[o + 2] / 255.0 * c.b))
	if giysi.a > 0.0:
		var yuz := -INF      # en yüksek ten köşesi: alın
		var ort := 0.0
		var say := 0
		for i in v2.size():
			if _ten(c2[i]):
				yuz = maxf(yuz, v2[i].y)
		if boyun == -INF:
			boyun = yuz - 0.24
		for i in v2.size():
			if v2[i].y < boyun and v2[i].y > 0.14 and not _ten(c2[i]):
				ort += c2[i].get_luminance()
				say += 1
		ort /= maxf(say, 1.0)
		for i in v2.size():
			if v2[i].y < boyun and v2[i].y > 0.14 and not _ten(c2[i]):
				var k := clampf(c2[i].get_luminance() / maxf(ort, 0.02), 0.45, 1.30)
				c2[i] = Color(minf(giysi.r * k, 1.0), minf(giysi.g * k, 1.0), minf(giysi.b * k, 1.0))
	var cev := func(ix: PackedInt32Array) -> PackedInt32Array:
		var r := PackedInt32Array()
		r.resize(ix.size())
		for i in ix.size():
			r[i] = yeni[ix[i]]
		return r
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = v2
	out[Mesh.ARRAY_NORMAL] = n2
	out[Mesh.ARRAY_COLOR] = c2
	out[Mesh.ARRAY_INDEX] = cev.call(taban)
	var lod := {}
	for k: float in kademe:
		var r: PackedInt32Array = cev.call(kademe[k])
		if not r.has(-1):      # kaba kademe tabanın köşelerinden seçilir; değilse atlanır
			lod[k] = r
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], lod)
	_ag[id] = am
	return am


static func _ten(c: Color) -> bool:
	return c.r > 0.42 and c.r - c.b > 0.13 and c.r / maxf(c.g, 0.01) > 1.24 and c.r / maxf(c.g, 0.01) < 1.75 and c.g > c.b * 1.05


## b'nin altındaki, goz'dan YAKIN'dan uzak bütün pişmiş kişi ağları
static func uygula(b: Node3D, goz: Vector3) -> void:
	var say := 0
	for n: MultiMeshInstance3D in b.find_children("*", "MultiMeshInstance3D", true, false):
		if n.multimesh == null or not n.multimesh.mesh is ArrayMesh:
			continue
		var sp: Dictionary = n.get_meta("crowd_spec", {})
		if sp.get("side", "") == "C" and not n.multimesh.mesh.has_meta("gderi"):
			var c: Color = sp.get("coat", Color.WHITE)
			n.multimesh.mesh = Crowd.civilian(c, str(sp.get("hat", "turban")), str(sp.get("pose", "")), SIVIL[hash(c.to_html()) % SIVIL.size()])
		elif sp.get("side", "") == "O" and str(sp.get("hat", "")) == "bork" and str(sp.get("model", "")) == "":      # kaftanın rengi modelde de dursun: üç yeniçeri modeli var
			var c: Color = sp.get("coat", Color.WHITE)
			if c.r < maxf(c.g, c.b):
				n.multimesh.mesh = Crowd.ottoman(c, "bork", str(sp.get("arm", "spear")), str(sp.get("pose", "")), "asker_yeniceri_mavi" if c.b > c.g else "asker_yeniceri_yesil")
		if not n.multimesh.mesh.has_meta("gderi"):
			continue
		var uzak: MultiMeshInstance3D = n.get_meta("crowd_twin") if n.has_meta("crowd_twin") else null
		var a := n.global_transform * n.get_aabb()
		if a.size.length() < 400.0 and goz.distance_to(goz.clamp(a.position, a.end)) < YAKIN:
			if uzak:
				uzak.multimesh.mesh = ag(n.multimesh.mesh)
				uzak.material_override = malzeme()
			continue
		n.multimesh.mesh = ag(n.multimesh.mesh)
		n.material_override = malzeme()
		say += 1
		if uzak:      # tek ağ kendi kademesini seçer, ikizi gerekmez
			n.visibility_range_end = UFUK
			uzak.layers = 0
			uzak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if OS.has_environment("HALIC_AG"):
		for id: String in _ag:
			print("AG ", (_ag[id] as ArrayMesh).surface_get_array_len(0), " ", (_ag[id] as ArrayMesh).surface_get_array_index_len(0) / 3, " ", ((_ag[id].get("_surfaces") as Array)[0] as Dictionary).get("lods", []).size() / 2)
	print("HALIC3D uzak kisi dugum=", say, " ag=", _ag.size())
