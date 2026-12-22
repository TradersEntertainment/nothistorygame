extends RefCounted
## class_name YOK (preload ile). Haliç suru ailesi (Blender'da taş taş örüldü: devir/atolye). Yalnız görünüş; çarpışma bölümün eski kutularında.
## Aynı düğümün bütün kopyaları tek MultiMesh: 209 parça ~60 çizim. Arkası olmayan panellerdir: denizden ve yoldan bakılır.
const ISIK := preload("res://scripts/world/ist/dis_isik.gd")
const YOL := "res://assets/models/g/sur_b1/"
const TON := Color(0.96, 0.92, 0.86)
const KOSE_RENK := ["sur_yuz", "sur_dip", "kule_dip", "kule_yuz", "kule_teras"]      # köşe rengi: aynı atlas her panoda başka ton
static var _mal := {}
static var _sahne := {}


## Listedeki bütün kümeler yüklü mü (yarım aile kurulmaz: bölge başına ya hep ya hiç)
static func var_mi(parca: Dictionary) -> bool:
	for k: String in parca:
		var ad := k.get_slice("/", 0)
		if not ResourceLoader.exists(YOL + ad + ".glb") or not ResourceLoader.exists(YOL + ad + "_renk.jpg"):
			return false
	return true


static func malzeme(ad: String) -> Material:
	if _mal.has(ad):
		return _mal[ad]
	var renk: Texture2D = load(YOL + ad + "_renk.jpg")
	if ad.begins_with("leke"):      # su izi, dip nemi, büyük ton lekesi: duvarı çarpar
		_mal[ad] = ISIK.carpan(renk)
		return _mal[ad]
	var kose := 0.0
	for b: String in KOSE_RENK:
		if ad.begins_with(b):
			kose = 1.0
	# Yol, konsol ve korkuluk alttan da görünür: tek yüzlü bırakılınca konsol aralıklarından gökyüzü sızıyordu
	var cift := ad.begins_with("yol") or ad.begins_with("konsol") or ad.begins_with("mazgal")
	_mal[ad] = ISIK.malzeme(renk, load(YOL + ad + "_orm.jpg"), load(YOL + ad + "_normal.jpg"),
		{"ton": Color.WHITE if ad == "bitki" else TON, "kose": kose}, ad == "bitki" or cift)
	return _mal[ad]


static func _ag(ad: String, dugum: String) -> Mesh:
	if not _sahne.has(ad):
		var s: Node = (load(YOL + ad + ".glb") as PackedScene).instantiate()
		var t := {}
		for n in [s] + s.find_children("*", "MeshInstance3D", true, false):
			if n is MeshInstance3D:
				t[String(n.name)] = (n as MeshInstance3D).mesh
		_sahne[ad] = t
		s.free()
	return (_sahne[ad] as Dictionary).get(dugum)


## parca: {"küme/düğüm": [[x, y, z, dönüş°], …]}; kok: parçaların sıfırı. atla: kurulmayacak kümeler.
static func kur(ebeveyn: Node3D, parca: Dictionary, kok: Vector3, atla: Array = []) -> Node3D:
	var g := Node3D.new()
	g.name = "SurAilesi"
	g.position = kok
	ebeveyn.add_child(g)
	for k: String in parca:
		var ad := k.get_slice("/", 0)
		if ad in atla or not ResourceLoader.exists(YOL + ad + ".glb"):
			continue
		var ag := _ag(ad, k.get_slice("/", 1))
		if ag == null:
			push_error("SURAILE eksik düğüm " + k)
			continue
		var l: Array = parca[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = ag
		mm.instance_count = l.size()
		for i in l.size():
			var p: Array = l[i]
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, deg_to_rad(p[3])), Vector3(p[0], p[1], p[2])))
		var mi := MultiMeshInstance3D.new()
		mi.name = k.get_slice("/", 1)
		mi.multimesh = mm
		mi.material_override = malzeme(ad)
		if ad.begins_with("leke"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("model", true)
		g.add_child(mi)
	return g
