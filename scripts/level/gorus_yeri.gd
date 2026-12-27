extends RefCounted
## AÇIK GÖRÜŞ YERİ: oyuncunun hedefi önü kapanmadan göreceği en yakın durağı seçer (tespit karesinde direk, kişi, sütun çıkmasın).
## Kurulum:  var y := GorusYeri.bul(oyuncu_yeri, [hedef, …], [[engel_merkezi, yarıçap], …], adaylar)     # hepsi aynı uzayda
## Döner:    durulan yer zaten açıksa Vector3.INF, yoksa adayların en yakını (hiçbiri açık değilse yine INF). Yükseklik sayılmaz

const PAY := 0.6      # aday, engelin merkezine bundan yakın olamaz (m)


static func acik(yer: Vector3, hedefler: Array, engeller: Array) -> bool:
	var a := Vector2(yer.x, yer.z)
	for h: Vector3 in hedefler:
		for e: Array in engeller:
			var m := Vector2((e[0] as Vector3).x, (e[0] as Vector3).z)
			if a.distance_to(m) < PAY or Geometry2D.get_closest_point_to_segment(m, a, Vector2(h.x, h.z)).distance_to(m) < float(e[1]):
				return false
	return true


static func bul(ben: Vector3, hedefler: Array, engeller: Array, adaylar: Array) -> Vector3:
	if acik(ben, hedefler, engeller):
		return Vector3.INF
	var en := Vector3.INF
	for c: Vector3 in adaylar:
		if (en == Vector3.INF or c.distance_to(ben) < en.distance_to(ben)) and acik(c, hedefler, engeller):
			en = c
	return en
