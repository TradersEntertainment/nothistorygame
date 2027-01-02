extends RefCounted
## YOL AÇ: yürüyen at, araba ya da bölük, yolunun üstünde duran oyuncunun içinden geçmez; onu yavaşça yana alır (katıya çarpınca
## durur). Sahneyi yürüten döngü her karede bir kez çağırır, düğüm kurulmaz.
##   const YolAc := preload("res://scripts/npc/yol_ac.gd")
##   YolAc.yana_al(oyuncu, at.global_position, yon, dt)                          yon: gidiş yönü (boyu önemsiz)
## Ayarlar: on / arka (merkezin önünde ve ardında kaç m temiz kalsın) · en (yarı genişlik) · hiz (yana alma hızı, m/sn)

const AYAR := {"on": 3.4, "arka": 4.6, "en": 1.5, "hiz": 3.2}


## Döner: oyuncu yoldaydı, yana alındı
static func yana_al(oyuncu: Player, merkez: Vector3, yon: Vector3, dt: float, ayar := {}) -> bool:
	if not is_instance_valid(oyuncu) or not oyuncu.is_inside_tree() or oyuncu.pinned:
		return false
	var a: Dictionary = AYAR.merged(ayar, true)
	var ileri := Vector3(yon.x, 0.0, yon.z).normalized()
	var yan := ileri.cross(Vector3.UP)
	var d := oyuncu.global_position - merkez
	var u := d.dot(ileri)
	var v := d.dot(yan)
	if u > float(a["on"]) or u < -float(a["arka"]) or absf(v) >= float(a["en"]) or absf(d.y) > 2.5:
		return false
	var taraf := 1.0 if v >= 0.0 else -1.0
	oyuncu.move_and_collide(yan * taraf * minf(float(a["en"]) - absf(v), float(a["hiz"]) * dt))
	return true
