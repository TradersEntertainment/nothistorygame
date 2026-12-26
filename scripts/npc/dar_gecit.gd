extends RefCounted
## DAR GEÇİT: tünelde, koridorda, merdiven sahanlığında kişi oyuncunun yanından geçer: önce karşı duvara yanaşır, oyuncuyu geçer,
## sonra yerine döner (dosdoğru yürüyen kişi kameranın içinden geçiyordu). Oyuncu yolda değilse düz yürür.
##   await DarGecit.gec(kisi, player, hedef, {"yan": 0.84})      # hedef dünyada
## Ayarlar: yan (duvara yanaşma, orta çizgiden m), hiz, eksen (geçidin uzayı: x enine, z boyuna; varsayılan dünya), iptal (Callable: true dönerse bırakır)

const AYAR := {"yan": 0.84, "hiz": 1.5, "eksen": Transform3D.IDENTITY, "iptal": Callable(), "ara": 0.95}


static func gec(kisi: Node3D, oyuncu: Node3D, hedef: Vector3, degis := {}) -> void:
	var a := AYAR.merged(degis, true)
	var e: Transform3D = a["eksen"]
	var t := e.affine_inverse()
	var iptal: Callable = a["iptal"]
	var birak := func() -> bool: return not is_instance_valid(kisi) or not kisi.is_inside_tree() or (iptal.is_valid() and iptal.call())
	if birak.call():
		return
	var h := t * hedef
	var d := t * kisi.global_position
	var o := t * oyuncu.global_position
	if not Stage.fast() and absf(h.z - d.z) > 0.3 and ((o.z - d.z) * (o.z - h.z) < 0.0 or absf(o.z - d.z) < 0.7):
		var s := 1.0 if o.x < 0.12 else -1.0
		var yon := signf(h.z - d.z)
		var x: float = s * float(a["yan"])
		if absf(d.x - x) > 0.12:
			await Stage.approach(kisi, e * Vector3(x, d.y, d.z + yon * 0.12), 0.0, a["hiz"])
		if birak.call():
			return
		o = t * oyuncu.global_position
		await Stage.approach(kisi, e * Vector3(x, d.y, o.z + yon * float(a["ara"])), 0.0, a["hiz"])
	if not birak.call():
		await Stage.approach(kisi, hedef, 0.0, a["hiz"])
