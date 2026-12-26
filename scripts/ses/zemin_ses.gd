extends RefCounted
## Ayağın altındaki zemin → adım sesi. Bölüme tek ses verilmez: aynı bölümde güvertede tahta, rıhtımda taş, çamurda çamur duyulur.
## Sıra: (1) katının ya da atalarının "adim" meta'sı, (2) sahneye eklenen bölge (bolge()), (3) düğüm adı, (4) sahnenin varsayılanı.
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
	["stone", ["kaldirim", "tasyol", "avlu", "sur_", "suryolu", "wall", "tower", "kule", "burc", "saray", "kilise", "ayasofya", "rihtim", "quay", "basamak", "stair"]],
]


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
	var z := kati(r["collider"])
	_yaz(String((r["collider"] as Node).get_parent().name) + "/" + String((r["collider"] as Node).name), z)
	return z


## Katının zemini; bir kez bulunur, üstüne yazılır (adım başına ad taraması olmaz)
static func kati(n: Node) -> String:
	if n.has_meta("_adim"):
		var h: String = n.get_meta("_adim")
		return h if h != "" else Audio.step_surface
	var z := ""
	var k := n
	var sahne := n.get_tree().current_scene
	for i in 6:
		if k == null or k == sahne:
			break
		if k.has_meta("adim"):
			z = str(k.get_meta("adim"))
			break
		if z == "" and i < 4:
			z = addan(String(k.name))
		k = k.get_parent()
	n.set_meta("_adim", z)
	return z if z != "" else Audio.step_surface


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
