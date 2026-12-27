extends RefCounted
## Ayağın altındaki zemin → adım sesi. Bölüme tek ses verilmez: aynı bölümde güvertede tahta, rıhtımda taş, çamurda çamur duyulur.
## Sıra: (1) katının ya da atalarının "adim" meta'sı, (2) sahneye eklenen bölge (bolge()), (3) katının kendi adı, (4) görünen yüzeyinin
## malzemesi (Props.mat deseni, Zemin yöresi, doku adı), (5) atalarının adı, (6) sahnenin varsayılanı.
## Yeni oyunda yalnız ADLAR ve bölgeler değişir. Denetim: tests/_cevre/zemin_tara.gd (bölümün katılarını sayar).

## Ses dosyaları: assets/audio/sfx/footstep_<zemin>_1..8.ogg; ses farkı (dB) hepsi kulağa eşit gelsin diye
const ZEMIN := {"stone": -13.0, "wood": -13.0, "soft": -13.0, "grass": -18.0, "mud": -16.0, "carpet": -13.0, "sand": -16.0, "water": -17.0,
	"rubble": -16.0, "office": -14.0}
## Düğüm adında geçen parça → zemin (küçük harf; ilk tutan). Adlar bütün oyunda bu kökleri taşır
const ADLAR := [
	["carpet", ["hali", "kilim", "carpet", "keceyer", "minder"]],
	["wood", ["guverte", "deck", "iskelekat", "iskelekalas", "iskelesi", "kayik", "boat", "kadirga", "gemi", "kalas", "plank", "kopru", "tahta", "wood", "merdiven", "ladder", "platform", "kizak", "kule_kat", "doseme", "ahsap"]],
	["rubble", ["moloz", "rubble", "gedik", "yikinti", "breach"]],
	["sand", ["kumsal", "sahil", "kiyizemin", "beach", "shore"]],
	["mud", ["camur", "mud", "balcik"]],
	["soft", ["toprak", "hendekrampa", "dibietek", "kapidolgu"]],
	["stone", ["kaldirim", "tasyol", "avlu", "sur_", "suryolu", "wall", "tower", "kule", "burc", "saray", "kilise", "ayasofya", "rihtim", "quay", "basamak", "stair"]],
]
## Malzemenin deseni ya da doku adı → zemin ("" : karar verme)
const DESEN := {"ashlar": "stone", "ashlar_far": "stone", "brick": "stone", "cobble": "stone", "flagstone": "stone", "marble": "stone", "tiles": "stone", "concrete": "stone",
	"kaldirim": "stone", "is_yer": "stone", "wood": "wood", "doseme": "wood", "dirt": "soft", "rubble": "rubble", "ofis_hali": "carpet"}
## Zemin.yore() paleti → çıplak arazinin sesi. Bölüm zaten doğal zemin seçtiyse (çimen, toprak, çamur, kum) o kalır
const YORE := {"trakya": "grass", "ordugah": "grass", "kusatma": "soft", "kiyi": "sand", "kurak": "soft", "kar": "mud"}
const DOGAL := ["grass", "soft", "mud", "sand"]
const VARSAYILAN := "-"      # yüzey tanındı, bölümün kendi sesi doğru: atalarının adına ("LandWalls" → taş) bakılmaz


static func bul(kisi: Node3D, yer := Vector3.INF) -> String:
	if kisi == null or not kisi.is_inside_tree():
		return Audio.step_surface
	if Audio.step_surface == "water":      # sel (24): her yer su
		return "water"
	var p := kisi.global_position if yer == Vector3.INF else yer
	var b := _bolgede(kisi, p)
	if b != "":
		return b
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p + Vector3.DOWN * 1.2, 1)
	if kisi is CollisionObject3D:
		q.exclude = [(kisi as CollisionObject3D).get_rid()]
	var r := kisi.get_world_3d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		_yaz("bosluk", Audio.step_surface)
		return Audio.step_surface
	var k: Node = r["collider"]
	var z := _dunya(k as CollisionObject3D, int(r["shape"])) if k.name == "WalkSolids" else kati(k)
	_yaz(String((r["collider"] as Node).get_parent().name) + "/" + String((r["collider"] as Node).name), z)
	return z


## Dünyanın tek gövdesi (WorldWalk): basılan parçanın kaynağı bilinir. Kaynağı yazılmayan parça arazidir (surun dışındaki tarla taş çalıyordu)
static func _dunya(k: CollisionObject3D, sekil: int) -> String:
	var ww := k.get_parent().get_node_or_null("WorldWalk")
	if ww == null:
		return Audio.step_surface
	var s: Variant = (ww.get("_src") as Dictionary).get(k.shape_find_owner(sekil))
	if s is Array:
		s = s[0]
	if s == null or not is_instance_valid(s):
		return Audio.step_surface if Audio.step_surface in DOGAL else "soft"
	var z := ""
	if s is MeshInstance3D and (s as MeshInstance3D).mesh != null and (s as MeshInstance3D).mesh.get_surface_count() > 0:
		z = malzemeden((s as MeshInstance3D).get_active_material(0))
	if z == "" or z == VARSAYILAN:
		z = addan(String((s as Node).name))
	return z if z != "" else "stone"


## Katının zemini; bir kez bulunur, üstüne yazılır (adım başına ad taraması olmaz)
static func kati(n: Node) -> String:
	if n.has_meta("_adim"):
		var h: String = n.get_meta("_adim")
		return h if h != "" else Audio.step_surface
	var z := addan(String(n.name))
	if z == "":
		z = yuzeyden(n)
	var k := n
	var sahne := n.get_tree().current_scene
	for i in 6:
		if k == null or k == sahne:
			break
		if k.has_meta("adim"):
			z = str(k.get_meta("adim"))
			break
		if z == "" and i > 0 and i < 4:
			z = addan(String(k.name))
		k = k.get_parent()
	if z == VARSAYILAN:
		z = ""
	if z == "" and not Audio.step_surface in DOGAL and _arazi_mi(n):
		z = "grass"      # adı ve malzemesi olmayan yükseklik haritası her zaman açık arazidir (taş adımı çalıyordu)
	n.set_meta("_adim", z)
	return z if z != "" else Audio.step_surface


static func _arazi_mi(n: Node) -> bool:
	for c in n.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is HeightMapShape3D:
			return true
	return false


## Katının görünen yüzeyi neyse o: kutunun kendi ağı, arazinin üst düğümü ya da Props.make_solid'in eşyası
static func yuzeyden(n: Node) -> String:
	var mi: MeshInstance3D = null
	for c in n.get_children():
		if c is MeshInstance3D:
			mi = c
			break
	if mi == null and n.get_parent() is MeshInstance3D:
		mi = n.get_parent()
	if mi == null and n.has_meta("esya"):
		mi = instance_from_id(n.get_meta("esya")) as MeshInstance3D
	if mi == null or mi.mesh == null or mi.mesh.get_surface_count() == 0:
		return ""
	return malzemeden(mi.get_active_material(0))


static func malzemeden(m: Material) -> String:
	if m == null:
		return ""
	if m.has_meta("yore"):
		return VARSAYILAN if Audio.step_surface in DOGAL else YORE.get(m.get_meta("yore"), VARSAYILAN)
	var d := ""
	if m.has_meta("desen"):
		d = m.get_meta("desen")
	elif m is BaseMaterial3D and (m as BaseMaterial3D).albedo_texture != null:
		d = (m as BaseMaterial3D).albedo_texture.resource_path.get_file().get_basename()
	var z: String = DESEN.get(d, "")
	return VARSAYILAN if z == "stone" and Audio.step_surface == "office" else z      # Büro'nun taş döşemesi kendi sesini korur


static func addan(ad: String) -> String:
	var a := ad.to_lower()
	for s: Array in ADLAR:
		for p: String in s[1]:
			if a.contains(p):
				return s[0]
	return ""


## Sahneye zemin bölgesi ekler (merkez, boyut; dönmüş olabilir): halı serili oda, çamurlu yol, su birikintisi. İç içeyse küçüğü kazanır
static func bolge(ata: Node3D, zemin: String, merkez: Vector3, boy: Vector3) -> Node3D:
	var b := Node3D.new()
	b.name = "AdimBolge_" + zemin
	b.position = merkez
	b.set_meta("boy", boy)
	b.set_meta("adim", zemin)
	b.add_to_group("adim_bolge")
	ata.add_child(b)
	return b


static func _bolgede(kisi: Node3D, p: Vector3) -> String:
	var en := INF
	var z := ""
	for b: Node3D in kisi.get_tree().get_nodes_in_group("adim_bolge"):
		if not b.is_visible_in_tree():
			continue
		var boy: Vector3 = b.get_meta("boy")
		var l := b.to_local(p)
		if absf(l.x) <= boy.x * 0.5 and absf(l.z) <= boy.z * 0.5 and absf(l.y) <= boy.y * 0.5 and boy.x * boy.z < en:
			en = boy.x * boy.z
			z = b.get_meta("adim")
	return z


## Bot koşusunda basılan her yeni katı bir kez günlüğe düşer: "ADIM_ZEMIN <bölüm> <katı> → <zemin>". Yanlış zemin bölüm bölüm buradan ayıklanır
static var _gorulen := {}
static var _bot := -1

static func _yaz(ad: String, z: String) -> void:
	if _bot < 0:
		_bot = 1 if "--autotest" in OS.get_cmdline_user_args() or GameState.autotest or OS.has_feature("movie") else 0
	if _bot == 0 or _gorulen.size() > 120 or _gorulen.has(ad + z):
		return
	_gorulen[ad + z] = true
	print("ADIM_ZEMIN %s %s → %s" % [Audio._scene_path.get_file().get_basename(), ad, z])
