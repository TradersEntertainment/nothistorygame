extends RefCounted
## GEÇİT ÖLÇER: bir hattın (barikat, kapı, gedik, çit) bir yanından öbürüne kaç yerden geçilebildiğini çarpışmadan ölçer.
##   0: kapalı. Sayaç ya da bayrak yanılır, bu dünyaya bakar. Bölüm denetiminde, kapı sınamasında, "yol açıldı mı" sorusunda.
## Kurulum: var n := GecitOlc.say(self, Vector3(-3, 0, 16), Vector3(3, 0, 16), Vector3(0, 0, -2.4), {"zemin": f})
##   (hattın önündeki sol uç, sağ uç, geçiş yönü ve boyu). Çarpışma az önce değiştiyse iki physics_frame bekleyip çağırın.
## Ayarlar: AYAR tablosu. Kişiler ve oyuncu engel sayılmaz.

const YerSor := preload("res://scripts/level/yer_sor.gd")
const AYAR := {
	"zemin": Callable(),      # (x, z) -> y; boşsa bölümün zemini, o da yoksa verilen noktanın yüksekliği
	"adim": 0.2,              # yan yana iki deneme arası (m)
	"yaricap": 0.3,           # geçen gövde
	"bel": 0.8,               # gövdenin ortasının yerden yüksekliği
	"maske": 1,
	"kisiler": ["persons", "player"],
}


static func say(host: Node3D, sol: Vector3, sag: Vector3, gidis: Vector3, degis := {}) -> int:
	var a := AYAR.merged(degis, true)
	var f := YerSor.bic(a["zemin"])
	var q := PhysicsShapeQueryParameters3D.new()
	var k := SphereShape3D.new()
	k.radius = float(a["yaricap"])
	q.shape = k
	q.collision_mask = int(a["maske"])
	q.exclude = _haric(host, a["kisiler"])
	var dunya := host.get_world_3d().direct_space_state
	var sutun := maxi(1, ceili(sol.distance_to(sag) / float(a["adim"])))
	var boy := maxi(1, ceili(gidis.length() / (k.radius * 0.8)))
	var n := 0
	for i in sutun + 1:
		var bas := sol.lerp(sag, float(i) / sutun)
		var acik := true
		for j in boy + 1:
			var p := bas + gidis * (float(j) / boy)
			if f.is_valid():
				p.y = float(f.call(p.x, p.z))
			q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, float(a["bel"]), 0))
			if not dunya.intersect_shape(q, 1).is_empty():
				acik = false
				break
		if acik:
			n += 1
	return n


static func _haric(host: Node, gruplar: Array) -> Array[RID]:
	var l: Array[RID] = []
	for g: String in gruplar:
		for n in host.get_tree().get_nodes_in_group(g):
			if n is CollisionObject3D:
				l.append((n as CollisionObject3D).get_rid())
			for c in n.find_children("*", "CollisionObject3D", true, false):
				l.append((c as CollisionObject3D).get_rid())
	return l
