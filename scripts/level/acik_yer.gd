extends RefCounted
## AÇIK YER: kişi çitin, kapının, sandığın içine konmasın; oyuncuyla arasına direk girmesin.
##   AcikYer.karsi(oyuncu, yon, {"kisi": 2})    → oyuncunun karşısında yan yana duracak yerler (boş, yüzü görünür; yon kapalıysa yana kayar)
##   AcikYer.orta(host, yer, 1.7, oyuncu_yeri)  → çevresi r metre boş olan en yakın yer (çevresinde dolaşılan iş: bağlama, düello, oyun);
##                                                eşit uzaklıktakilerden verilen noktaya (oyuncuya) yakın olan
## Ayar (karsi): "kisi" kaç kişi · "uzak" oyuncudan (m) · "ara" iki kişinin arası (m). Görünen görünmez bütün katılara bakar, kişileri saymaz.

const KARSI := {"kisi": 1, "uzak": 1.7, "ara": 1.2}
const BOY := 1.1              # bakılan kapsülün boyu; altı zeminden 0,45 m yukarıda (eşik, taş engel sayılmaz)
const GENIS := 0.3            # bir kişinin yarım eni
const YON_CEZA := 0.35        # verilen yönden sapmanın bedeli (radyan başına); kapalı yer ve görünmeyen yüz 1


static func karsi(oyuncu: Player, yon: Vector3, ayar := {}) -> Array[Vector3]:
	var a := KARSI.merged(ayar, true)
	var n := int(a["kisi"])
	var p := oyuncu.global_position
	var goz := oyuncu.camera.global_position
	var duz := Vector3(yon.x, 0, yon.z).normalized()
	var en: Array[Vector3] = []
	var en_c := INF
	for k in 24:
		var aci := deg_to_rad(15.0 * ((k + 1) / 2) * (1 if k % 2 else -1))
		var c := absf(aci) * YON_CEZA
		if c >= en_c:
			break
		var d := duz.rotated(Vector3.UP, aci)
		var yan := d.cross(Vector3.UP)
		var l: Array[Vector3] = []
		for i in n:
			var q := p + d * float(a["uzak"]) + yan * float(a["ara"]) * (i - (n - 1) * 0.5)
			l.append(q)
			c += float(not bos(oyuncu, q, GENIS)) + float(not gorunur(oyuncu, goz, q + Vector3(0, 1.35, 0)))
		if c < en_c:
			en_c = c
			en = l
	return en


static func orta(host: Node3D, yer: Vector3, r: float, yakin := Vector3.INF, en_cok := 4.0) -> Vector3:
	var b := yer + Vector3(0, 1.0, 0)
	var u := 0.0
	while u <= en_cok:
		var en := Vector3.INF
		for i in (1 if u == 0.0 else 16):
			var q := yer + Vector3(sin(TAU * i / 16.0), 0, cos(TAU * i / 16.0)) * u
			if bos(host, q, r) and (u == 0.0 or gorunur(host, b, q + Vector3(0, 1.0, 0))) \
					and (en == Vector3.INF or (yakin != Vector3.INF and q.distance_to(yakin) < en.distance_to(yakin))):
				en = q
		if en != Vector3.INF:
			return en
		u += 0.35
	return yer


## Bu noktada r yarıçaplı bir şey durur mu
static func bos(host: Node3D, q: Vector3, r: float) -> bool:
	var sk := PhysicsShapeQueryParameters3D.new()
	var s := CylinderShape3D.new()
	s.radius = r
	s.height = BOY
	sk.shape = s
	sk.collision_mask = 1
	sk.transform = Transform3D(Basis(), q + Vector3(0, 0.45 + BOY * 0.5, 0))
	for h: Dictionary in host.get_world_3d().direct_space_state.intersect_shape(sk, 16):
		if _engel(h["collider"]):
			return false
	return true


static func gorunur(host: Node3D, a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	var haric: Array[RID] = []
	for k in 6:
		q.exclude = haric
		var h := host.get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty():
			return true
		if _engel(h["collider"]):
			return false
		haric.append(h["rid"])
	return true


static func _engel(c: Object) -> bool:
	if not c is StaticBody3D or str((c as Node).name).begins_with("Interact"):
		return false
	var n := c as Node
	while n != null:
		if n is Person or n is Soldier or n is Player:
			return false
		n = n.get_parent()
	return true
