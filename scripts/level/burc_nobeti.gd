extends RefCounted
## BURÇ NÖBETİ: burç, kule, tabya gibi düz tepelere ikişer üçer nöbetçi koyar (Crowd'un pişmiş figürü: yakında gerçek model, uzakta
## siluet; yerinde hafifçe kıpırdar, WallCrowd çalışınca gerçek askere dönüşür). Ucuzdur: tür başına bir çizim.
## Kurulum:  BurcNobeti.kur(host, [[Vector3 tepe ortası, Vector2 yarım en ve derinlik], …], {"kim": […]})   # host yereli; +z gözlenen yön
## Ayarlar:  "kim" [Crowd tanımı, …] sırayla dağıtılır; ya da "rol": "biz_nobetci"; ya da "donem": "1815" (o dönemin nöbetçisi)
##           "sayi" Vector2i(en az, en çok) · "kipir" (true) · "tohum"

const RolKisi := preload("res://scripts/level/rol_kisi.gd")

## Tepedeki duruş yerleri (yarım ölçüye oranla): önce gözlenen yöndeki korkuluk, sonra yanlar
const YERLER := [Vector2(0.38, 0.62), Vector2(-0.37, 0.64), Vector2(-0.68, 0.1), Vector2(0.7, -0.15), Vector2(0.0, -0.6)]


static func kur(host: Node3D, tepeler: Array, ayar := {}) -> Node3D:
	var kok := Node3D.new()
	kok.name = "BurcNobeti"
	kok.set_meta("no_walk", true)
	host.add_child(kok)
	var kim: Array = ayar.get("kim", RolKisi.kalabalik(RolKisi.sec(ayar)))
	if kim.is_empty():
		kim = [{"side": "O", "arm": "spear"}]
	var sayi: Vector2i = ayar.get("sayi", Vector2i(2, 3))
	var tohum: int = ayar.get("tohum", 0)
	var liste: Array = []
	for k in tepeler.size():
		var orta: Vector3 = tepeler[k][0]
		var yari: Vector2 = tepeler[k][1]
		for i in mini(sayi.x + (k + tohum) % (sayi.y - sayi.x + 1), YERLER.size()):
			var o: Vector2 = YERLER[i]
			var bakis := -o.x * 0.6 + 0.3 * sin(k * 2.3 + i * 4.1 + tohum)      # hepsi aynı yöne dikilmesin
			liste.append([Transform3D(Basis(Vector3.UP, bakis), orta + Vector3(o.x * yari.x, 0.0, o.y * yari.y)), kim[liste.size() % kim.size()]])
	var dugum := Crowd.place(kok, liste, true, false, null, "saf")
	if ayar.get("kipir", true):
		kipirdat(kok, dugum)
	return kok


## Crowd.place'in döndürdüğü figürler yerinde eğilip doğrulur, yana kayar (donuk durmazlar)
static func kipirdat(kok: Node3D, dugum: Array) -> void:
	var sal := preload("res://scripts/level/far_sway.gd").new()
	kok.add_child(sal)
	for m in dugum:
		if m is MultiMeshInstance3D:
			sal.add(m)
