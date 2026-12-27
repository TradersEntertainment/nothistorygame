extends RefCounted
## Siper süresi: yaylım uyarısı, oyuncunun en yakın sipere YÜRÜYEREK varmasına yetecek kadar sürer (yanında siper varken
## kısa, uzaktayken uzun). Uyarı başlarken bir kez sorulur.
##   const SiperSure := preload("res://scripts/level/siper_sure.gd")
##   var sn := SiperSure.uyari_sn(oyuncu.global_position, siperler, Player.WALK * oyuncu.hiz(), {"enaz": 2.6, "r": 2.6, "arka": true})
##   isaret(SiperSure.en_yakin(oyuncu.global_position, siperler))
## Ayarlar: r siperin koruduğu yarıçap (m) · arka: true ise yalnız siperin ardı (+Z) korur, önden gelen yanından dolaşır ·
##   en siperin yarı genişliği (dolaşma payı) · enaz / encok uyarının sınırları (sn) · tepki fark edip dönme payı (sn)

const AYAR := {"r": 3.0, "arka": false, "en": 1.6, "enaz": 2.6, "encok": 4.8, "tepki": 0.7}


## Korunan yere varılacak en kısa yol (m); zaten korunuyorsa 0
static func yol(p: Vector3, siperler: Array, ayar := {}) -> float:
	var a: Dictionary = AYAR.merged(ayar, true)
	var r: float = a["r"]
	var iyi := INF
	for c: Vector3 in siperler:
		var d := Vector2(p.x - c.x, p.z - c.z)
		if not a["arka"] or d.y > 0.0:
			iyi = minf(iyi, maxf(0.0, d.length() - r))
			continue
		for yan: float in [-1.0, 1.0]:      # önünden: yanından dolaşıp ardına
			iyi = minf(iyi, d.distance_to(Vector2(yan * minf(float(a["en"]), r * 0.95), 0.1)))
	return iyi


static func uyari_sn(p: Vector3, siperler: Array, hiz: float, ayar := {}) -> float:
	var a: Dictionary = AYAR.merged(ayar, true)
	return clampf(yol(p, siperler, a) / maxf(hiz, 0.5) + float(a["tepki"]), a["enaz"], a["encok"])


static func en_yakin(p: Vector3, siperler: Array) -> Vector3:
	var iyi := Vector3.INF
	for c: Vector3 in siperler:
		if iyi == Vector3.INF or Vector2(p.x - c.x, p.z - c.z).length_squared() < Vector2(p.x - iyi.x, p.z - iyi.z).length_squared():
			iyi = c
	return iyi
