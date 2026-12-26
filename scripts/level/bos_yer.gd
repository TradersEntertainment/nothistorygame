extends RefCounted
## Oyuncunun başladığı (ya da sahnenin oynandığı) yeri boş tutar: Dressing.auto oraya ateş başı, yük, çuval yığını koymaz.
## Kurulum, sahne eklendiği karede: preload("res://scripts/level/bos_yer.gd").kur(self, [BASLANGIC])      # noktalar host'un yerelinde
## Ayar: yaricap (m) nokta çevresinde boş kalan pay. Dressing kümeyi alanın kenarından 3 m öteye koyar, kümenin kendisi ~2,5 m'dir.

const YARICAP := 1.6
const KATMAN := 2      # etkileşim katmanı: Dressing._near_interact bu katmanın alanlarına bakar; oyuncunun E ışını alanı görmez


## Döner: kurulan alanlar (gerekmez olunca queue_free edilebilir; durması zararsız: izlemez, itmez)
static func kur(host: Node3D, noktalar: Array, yaricap := YARICAP) -> Array[Area3D]:
	var cikan: Array[Area3D] = []
	for p: Vector3 in noktalar:
		var a := Area3D.new()
		a.name = "BosYer"
		a.monitoring = false
		a.collision_layer = KATMAN
		a.collision_mask = 0
		var c := CollisionShape3D.new()
		var s := SphereShape3D.new()
		s.radius = yaricap
		c.shape = s
		a.add_child(c)
		a.position = p + Vector3(0, 1.0, 0)
		host.add_child(a)
		cikan.append(a)
	return cikan
