extends RefCounted
## class_name YOK (preload ile). Blender'da tek tek taştan örülmüş sur parçaları ve top mevzisi eşyası (devir/blender/top). Yalnız görünüş: çarpışma
## bölümün eski kutularında kalır. Parça başına tek malzeme (renk + AO/pürüz/metal + kabartma atlası).
## Dilim 2,5 m: x 0…1,2 diş, 1,2…2,5 korkuluk; y 0 = yol üstü; dış yüz z −1,12.
const ISIK := preload("res://scripts/world/ist/dis_isik.gd")
const YOL := "res://assets/models/g/top/"
const DILIM := 2.5
static var _mal := {}
static var _ag := {}


static func var_mi(ad := "mazgal_a") -> bool:
	return ResourceLoader.exists(YOL + ad + ".glb") and ResourceLoader.exists(YOL + ad + "_renk.jpg")


static func malzeme(ad: String) -> Material:
	if not _mal.has(ad):
		_mal[ad] = ISIK.malzeme(load(YOL + ad + "_renk.jpg"), load(YOL + ad + "_orm.jpg"), load(YOL + ad + "_normal.jpg"),
			{"ton": Color(0.96, 0.92, 0.86) if ad.begins_with("mazgal") or ad.begins_with("yol") else Color.WHITE})
	return _mal[ad]


## GLB sahnesinin bütün ağlarına kümenin malzemesini giydirir.
static func giydir(kok: Node, ad: String) -> void:
	for n in kok.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = malzeme(ad)
	if kok is MeshInstance3D:
		(kok as MeshInstance3D).material_override = malzeme(ad)


static func ag(ad: String, dugum := "") -> Mesh:
	var k := ad + "/" + dugum
	if not _ag.has(k):
		var s: Node = (load(YOL + ad + ".glb") as PackedScene).instantiate()
		var bul := s.find_child(dugum, true, false) if dugum != "" else null
		if bul == null:
			for n in ([s] + s.find_children("*", "MeshInstance3D", true, false)):
				if n is MeshInstance3D:
					bul = n
					break
		_ag[k] = (bul as MeshInstance3D).mesh
		s.free()
	return _ag[k]


static func koy(ebeveyn: Node3D, ad: String, xf: Transform3D, dugum := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Kit_" + (dugum if dugum != "" else ad)
	mi.mesh = ag(ad, dugum)
	mi.material_override = malzeme(ad)
	mi.transform = xf
	ebeveyn.add_child(mi)
	return mi


## Mazgallı korkuluk + döşeme: `bas` ilk dişin sol kenarı (x), y yol üstü, z topun kök hizası; n dilim; `top_i` top mazgalının sırası (-1 yok).
static func mevzi(ebeveyn: Node3D, bas: float, y: float, z: float, n: int, top_i := -1, tohum := 0) -> void:
	for k in n:
		var xf := Transform3D(Basis.IDENTITY, Vector3(bas + k * DILIM, y, z))
		koy(ebeveyn, "mazgal_top" if k == top_i else ["mazgal_a", "mazgal_b", "mazgal_c"][(k * 5 + tohum) % 3], xf)
		if var_mi("yol_a") and var_mi("yol_b"):
			koy(ebeveyn, ["yol_a", "yol_b"][(k + tohum) % 2], xf)


## Küçük tunç top (Blender): kundak + iki teker kökte, namlu `pivot` düğümünde (muylu ekseni). Eski kutu ağları gizlenir.
static func top(kok: Node3D, pivot: Node3D) -> bool:
	if not var_mi("kucuk_top") or OS.get_environment("TASKIT0") == "1":
		return false
	var s: Node3D = (load(YOL + "kucuk_top.glb") as PackedScene).instantiate()
	for n in kok.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).visible = false
	giydir(s, "kucuk_top")
	var namlu := s.find_child("Namlu", true, false) as Node3D
	kok.add_child(s)
	if namlu != null:
		namlu.owner = null
		namlu.get_parent().remove_child(namlu)
		pivot.add_child(namlu)
		namlu.transform = Transform3D.IDENTITY
	return true


## Mevzi eşyası: ad → dünya/yerel dönüşüm (derece)
static func esya(ebeveyn: Node3D, ad: String, yer: Vector3, donus := Vector3.ZERO, kume := "mevzi_esya") -> MeshInstance3D:
	return koy(ebeveyn, kume, Transform3D(Basis.from_euler(donus * PI / 180.0), yer), ad)


## Ucu yerde (`alt`), üstü `ust` noktasına yaslanan sopalı alet (kepçe, sünger, tokmak: ana ekseni Y, ucu +Y)
static func daya(ebeveyn: Node3D, ad: String, alt: Vector3, ust: Vector3, don := 0.0) -> MeshInstance3D:
	var y := (ust - alt).normalized()
	var x := y.cross(Vector3(0, 0, 1)).normalized()
	return koy(ebeveyn, "mevzi_esya", Transform3D(Basis(x, y, x.cross(y)) * Basis(Vector3.UP, deg_to_rad(don)), alt), ad)


## Top mevzisinin eşyası (kök = topun kökü, `yy` = döşeme üstü): barut fıçıları (biri açık, kapağı dayalı), hartuç torbaları, gülle yığını,
## diş duvarına dayalı kepçe ve sünger, su kovası, takoz, manivela. Yürünen yeri kapatan iki fıçıya silindir çarpışma konur.
static func mevzi_esya(kok: Node3D, yy := 0.02) -> bool:
	if not var_mi("mevzi_esya") or OS.get_environment("TASKIT0") == "1":
		return false
	esya(kok, "FiciAcik", Vector3(-1.62, yy, 0.06), Vector3(0, 20, 0))
	esya(kok, "FiciKapak", Vector3(-1.60, yy + 0.184, 0.42), Vector3(72, 0, 0))
	esya(kok, "FiciKapali", Vector3(-2.10, yy, 0.50), Vector3(0, 70, 0))
	for t: Array in [["Hartuc", Vector3(-1.24, yy, 0.62), 0.0], ["Hartuc", Vector3(-1.44, yy, 0.80), 75.0], ["Hartuc", Vector3(-1.68, yy, 0.74), 150.0],
			["HartucYatik", Vector3(-1.16, yy, 0.98), -35.0]]:
		esya(kok, t[0], t[1], Vector3(0, t[2], 0))
	esya(kok, "GulleYigini", Vector3(1.38, yy, 0.62), Vector3(0, 90, 0))
	daya(kok, "Kepce", Vector3(0.98, yy, 0.18), Vector3(0.90, 1.60, -0.50), 180.0)
	daya(kok, "Sunger", Vector3(1.34, yy, 0.12), Vector3(1.42, 1.60, -0.50), 60.0)
	esya(kok, "Kova", Vector3(1.78, yy, 0.02), Vector3(0, 35, 0))
	esya(kok, "Kama", Vector3(0.62, yy, 1.05), Vector3(0, 120, 0))
	for f: Array in [[Vector3(-1.62, 0.36, 0.06), 0.27, 0.72], [Vector3(-2.10, 0.36, 0.50), 0.27, 0.72]]:
		var b := StaticBody3D.new()
		var c := CollisionShape3D.new()
		var sil := CylinderShape3D.new()
		sil.radius = f[1]
		sil.height = f[2]
		c.shape = sil
		b.position = f[0]
		b.add_child(c)
		kok.add_child(b)
	return true
