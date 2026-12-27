extends RefCounted
## KUCAK ÖRTÜSÜ: yerde bağdaş kuran entarili/etekli kişinin kucağı. Tripo modellerinin eteği tek kabuk; bağdaşta uyluk ve baldır
## kemiklerine dağılmış üçgenler geriliyor, ters dönüyor, kucak "yırtık kumaş yığını" gibi duruyordu. Otururken modelin bel altı
## çizilmez; yerine kalçaya bağlı, dizlerin üstünden yere inen tek parça kumaş konur.
## Biçim modelin KENDİ oturuşundaki kalça, diz, bilek, ayak ve el kemiklerinden, doku kişinin ayaktaki eteğinin çevresinden bir kez
## çıkarılır (C:/oyun/arac/kadro/kucak_ortu.py) ve modelin yanına yazılır: assets/models/g/kadro/kumas/<ad>_kucak.json.
## Verisi olmayan model eskisi gibi oturur. Kırpılmış ağ, örtü ve malzeme model başına bir kez kurulur, saklanır.
## İskemlede oturan uzun cüppeli (Galileo, Marco Polo) ayrı veri kullanır: <ad>_isk_kucak.json (kucak_iskemle.py); orada atılacak
## üçgenlerin listesi ("atma") de verinin içindedir, çünkü cüppenin arkası ve ayaklar kalır.
## GDERI_KUCAK=1: açık, 0: kapalı.

const Kumas43 = preload("res://scripts/npc/g_deri_kumas.gd")
const Isik = preload("res://scripts/npc/kisi_isik.gd")
const SURUM := 1
const VARSAYILAN := true
static var ACIK := (OS.get_environment("GDERI_KUCAK") != "0") if OS.has_environment("GDERI_KUCAK") else VARSAYILAN

static var _veri := {}         # ad → Dictionary (yoksa boş)
static var _ag := {}           # ağ kimliği|ad → kırpılmış ağ
static var _ortu := {}         # ad|bağ → örtü ağı
static var _malz := {}         # ad|gece|ton → malzeme
static var _doku := {}         # ad → doku


static func _oku(ad: String) -> Dictionary:
	if not _veri.has(ad):
		_veri[ad] = {}
		var yol := Kumas43.DIZIN + ad + "_kucak.json"
		if FileAccess.file_exists(yol):
			var d = JSON.parse_string(FileAccess.get_file_as_string(yol))
			if d is Dictionary and int(d.get("surum", 0)) == SURUM:
				_veri[ad] = d
	return _veri[ad]


static func var_mi(ad: String) -> bool:
	return ACIK and not _oku(ad).is_empty()


## Kişinin oturuşu değişince (otur: bağdaş yerine oturdu mu) örtüyü koyar ya da kaldırır; değişmediyse iş yok
static func uygula(model: Node3D, ad: String, otur: bool, gece: bool, ton: Color, ces := 0) -> void:
	if otur == (model.get_meta("kucak_acik", false) as bool):
		return
	if not var_mi(ad):
		return
	model.set_meta("kucak_acik", otur)
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.has_meta("kucak_ortusu"):
			mi.visible = otur and str(mi.get_meta("kucak_ortusu")) == ad
			continue
		if not otur:
			if mi.has_meta("kucak_asil"):
				mi.mesh = mi.get_meta("kucak_asil")
				mi.remove_meta("kucak_asil")
			continue
		if mi.mesh == null or mi.skin == null:
			continue
		var kirp := _kirp(mi, ad)
		if kirp == null:
			continue
		var ust: Array[Material] = []
		for si in mi.mesh.get_surface_count():
			ust.append(mi.get_surface_override_material(si))
		mi.set_meta("kucak_asil", mi.mesh)
		mi.mesh = kirp
		for si in ust.size():
			mi.set_surface_override_material(si, ust[si])
		if mi.get_parent().get_node_or_null("Kucak_" + ad) == null:
			var o := _ortu_ag(mi, ad)
			if o:
				var om := MeshInstance3D.new()
				om.name = "Kucak_" + ad
				om.set_meta("kucak_ortusu", ad)
				om.mesh = o
				om.skin = mi.skin
				om.transform = mi.transform
				om.layers = mi.layers
				om.cast_shadow = mi.cast_shadow
				om.visibility_range_end = mi.visibility_range_end
				om.set_meta("birlik_yok", true)
				om.set_meta("gderi", ad.trim_suffix("_isk"))
				om.material_override = _malzeme(mi, ad, gece, ton, ces)
				mi.get_parent().add_child(om)
				om.skeleton = mi.skeleton


static func _bag_adlari(mi: MeshInstance3D) -> PackedStringArray:
	var skel := mi.get_node_or_null(mi.skeleton) as Skeleton3D
	var r := PackedStringArray()
	for b in mi.skin.get_bind_count():
		var nm := str(mi.skin.get_bind_name(b))
		if nm == "" and skel and mi.skin.get_bind_bone(b) >= 0:
			nm = skel.get_bone_name(mi.skin.get_bind_bone(b))
		r.append(nm)
	return r


## Modelin ağı, bel altı üçgenleri çıkarılmış (köşe sırası aynı kalır: kendi gölgesi köşe numarasıyla okunur). Bacağı olmayan ağda null
static func _kirp(mi: MeshInstance3D, ad: String) -> Mesh:
	var key := "%d|%s" % [mi.mesh.get_instance_id(), ad]
	if _ag.has(key):
		return _ag[key]
	_ag[key] = null
	var bel := float(_oku(ad)["bel"]) - 0.004
	var atma := Marshalls.base64_to_raw(str(_oku(ad).get("atma", "")))      # üçgen başına bir bit
	if not atma.is_empty():
		var say := 0
		for si in mi.mesh.get_surface_count():
			say += mi.mesh.surface_get_array_index_len(si) / 3
		if say != int(_oku(ad)["ucgen"]):
			return null
	var sira := -1
	var bag := _bag_adlari(mi)
	var kol := PackedByteArray()
	var bacak := PackedByteArray()
	for nm in bag:
		kol.append(1 if nm.contains("Hand") or nm.contains("arm") or nm.contains("Finger") or nm.contains("Thumb") else 0)
		bacak.append(1 if nm.contains("Thigh") or nm.contains("Calf") or nm.contains("Foot") else 0)
	var im := ImporterMesh.new()
	var bs: int = mi.mesh.get_blend_shape_count()
	if bs > 0 or not mi.mesh is ArrayMesh:
		return null
	var atilan := 0
	for si in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(si)
		if not arr[Mesh.ARRAY_INDEX] is PackedInt32Array or not arr[Mesh.ARRAY_BONES] is PackedInt32Array:
			return null
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var bpv := bo.size() / maxi(v.size(), 1)
		var kl := PackedByteArray()
		kl.resize(v.size())
		for k in v.size():
			var w := 0.0
			for j in bpv:
				if kol[bo[k * bpv + j]]:
					w += we[k * bpv + j]
			kl[k] = 1 if w >= 0.1 else 0
		var yx := PackedInt32Array()
		for t in range(0, ix.size(), 3):
			var a := ix[t]
			var b := ix[t + 1]
			var c := ix[t + 2]
			sira += 1
			if (kl[a] + kl[b] + kl[c] == 0 and (v[a].y + v[b].y + v[c].y) / 3.0 < bel) if atma.is_empty() else atma[sira >> 3] & (1 << (sira & 7)) != 0:
				atilan += 1
				continue
			yx.append(a)
			yx.append(b)
			yx.append(c)
		if yx.is_empty():
			return null
		arr[Mesh.ARRAY_INDEX] = yx
		var bicim: int = mi.mesh.surface_get_format(si) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, mi.mesh.surface_get_material(si), "", bicim)
	if atilan < 200:
		return null
	im.generate_lods(25.0, 60.0, [])
	_ag[key] = im.get_mesh()
	return _ag[key]


static func _ortu_ag(mi: MeshInstance3D, ad: String) -> Mesh:
	var kal := _bag_adlari(mi).find("Pelvis")
	var key := "%s|%d" % [ad, kal]
	if _ortu.has(key) or kal < 0:
		return _ortu.get(key)
	var d := _oku(ad)
	var nt := int(d["nt"])
	var ns := int(d["ns"])
	var h := Marshalls.base64_to_raw(str(d["veri"]))
	var n := (nt + 1) * ns
	if h.size() != n * 9:
		push_warning("KUCAK %s: veri boyu tutmuyor" % ad)
		_ortu[key] = null
		return null
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var uv := PackedVector2Array()
	var bo := PackedInt32Array()
	var we := PackedFloat32Array()
	for k in n:
		var o := k * 9
		v.append(Vector3(h.decode_s16(o), h.decode_s16(o + 2), h.decode_s16(o + 4)) / 20000.0)
		nr.append(Vector3(h.decode_s8(o + 6), h.decode_s8(o + 7), h.decode_s8(o + 8)).normalized())
		uv.append(Vector2(float(k % (nt + 1)) / nt * 0.998 + 0.001, lerpf(0.02, 0.985, float(k / (nt + 1)) / (ns - 1))))
		bo.append_array([kal, 0, 0, 0])
		we.append_array([1.0, 0.0, 0.0, 0.0])
	var ix := PackedInt32Array()
	for j in ns - 1:
		for i in nt:
			var a := j * (nt + 1) + i
			var c := a + nt + 1
			ix.append_array([a, a + 1, c, a + 1, c + 1, c])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_BONES] = bo
	arr[Mesh.ARRAY_WEIGHTS] = we
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_ortu[key] = m
	return m


static func _resim(b64: String) -> Image:
	if b64 == "":
		return null
	var img := Image.new()
	if img.load_jpg_from_buffer(Marshalls.base64_to_raw(b64)) != OK or img.is_empty():
		return null
	img.generate_mipmaps()
	return img


## Kişinin kendi malzemesinin eşi (g_deri.gd _malzeme): yalnız dokusu eteğin açılımı
static func _malzeme(mi: MeshInstance3D, ad: String, gece: bool, ton: Color, ces: int) -> Material:
	var key := "%s|%d|%s|%d" % [ad, int(gece), ton.to_html(), ces] + Isik.ek()
	var dk := "%s|%d" % [ad, ces]
	if _malz.has(key):
		return _malz[key]
	if not _doku.has(dk):
		var v := _oku(ad)
		var img: Image = _resim(str(v.get("doku_c%d" % ces, ""))) if ces > 0 else null      # ÇEŞİT: kişinin kumaş rengi
		if img == null:
			img = _resim(str(v.get("doku", "")))      # yoksa ya da bozuksa örtünün kendi dokusu
		_doku[dk] = ImageTexture.create_from_image(img) if img != null else null
	var src := mi.mesh.surface_get_material(0) as BaseMaterial3D
	var mm: BaseMaterial3D = src.duplicate() if src else StandardMaterial3D.new()
	mm.next_pass = null
	mm.normal_enabled = false
	if _doku[dk] != null:      # hiçbiri okunamadıysa kişinin kendi dokusu kalır (asla dokusuz)
		mm.albedo_texture = _doku[dk]
	mm.albedo_color = mm.albedo_color * ton
	mm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mm.specular_mode = BaseMaterial3D.SPECULAR_TOON
	mm.metallic_specular = 0.2
	mm.roughness = 0.9
	mm.metallic = 0.0
	mm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mm.disable_receive_shadows = true
	mm.rim_enabled = true
	mm.rim = 0.12
	mm.rim_tint = 0.5
	Isik.uygula(mm)
	if gece:
		mm.emission_enabled = true
		mm.emission = Color.WHITE
		mm.emission_texture = mm.albedo_texture
		mm.emission_energy_multiplier = 0.32      # g_deri.gd GECE_DOLGU
		mm.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	_malz[key] = mm
	return mm
