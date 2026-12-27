extends RefCounted
## YAMAÇ İŞARETİ: yanları dik, yalnız önünden çıkılan yamaç (gedik molozu, rampa). Oyuncu yandaysa işaret önce yamacın eteğini,
## önüne geçince tepesini gösterir (tepeyi yandan gören oyuncu dik yüze yürüyüp yerinde sayıyordu).
## Kurulum: her karede  hud.set_objective(yazi, YamacIsareti.yer(player.global_position, tepe, etek, 2.2))
## Ayarlar: tepe, etek (dünya), yari_en (çıkılabilen orta şeridin yarısı, m)

static func yer(p: Vector3, tepe: Vector3, etek: Vector3, yari_en: float) -> Vector3:
	var eks := Vector2(tepe.x - etek.x, tepe.z - etek.z)
	if eks.length() < 0.1:
		return tepe
	var d := Vector2(p.x - etek.x, p.z - etek.z)
	return etek if absf(d.cross(eks.normalized())) > yari_en else tepe
