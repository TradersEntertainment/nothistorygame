extends RefCounted
## KADRAJ: kameranın yerinden oynamadığı kısa sahnede bütün dünya kurulmasın diye "bu alan kareye girer mi" sorusu.
##   gun.kadraj = Kadraj.kur(goz, bakilan)      # CampDay, World1453.build (SiegeField); add_child'dan önce, bölgenin yerelinde
##   if Kadraj.girer(kadraj, Rect2(x, z, en, boy)): _kur_orayi()      # boş kadraj: her yer girer (oyuncunun gezdiği bölüm)
## ayar: "aci" yatay yarım açı (derece; geniş ekran ve en geniş görüş ayarı dahil) · "uzak" gözün gördüğü en uzak yer (m, tepelerin
## ardı görünmüyorsa oraya kadar) · "yakin" arkada kalsa da kurulan çevre (m: karenin içine düşen gölge, yakından gelen ses)

const VARSAYILAN := {"aci": 75.0, "uzak": 5000.0, "yakin": 60.0}
static var kapali := false      # ölçüm ve kare karşılaştırması: kapalıyken her sahne bütün dünyayı kurar


static func kur(goz: Vector3, bak: Vector3, ayar := {}) -> Dictionary:
	if kapali:
		return {}
	var k := VARSAYILAN.duplicate()
	k.merge(ayar, true)
	k["goz"] = Vector2(goz.x, goz.z)
	k["yon"] = Vector2(bak.x - goz.x, bak.z - goz.z).normalized()
	return k


## Bölgenin yerelinden dünyaya (xf yalnız döner ve öteler)
static func tasi(k: Dictionary, xf: Transform3D) -> Dictionary:
	if k.is_empty():
		return k
	var g := xf * Vector3(k["goz"].x, 0.0, k["goz"].y)
	var y := xf.basis * Vector3(k["yon"].x, 0.0, k["yon"].y)
	var o := k.duplicate()
	o["goz"] = Vector2(g.x, g.z)
	o["yon"] = Vector2(y.x, y.z).normalized()
	return o


## r: (x, z) dikdörtgeni, kadrajla aynı eksende
static func girer(k: Dictionary, r: Rect2) -> bool:
	if k.is_empty():
		return true
	var g: Vector2 = k["goz"]
	if g.distance_to(g.clamp(r.position, r.end)) <= float(k["yakin"]):
		return true
	var a := deg_to_rad(float(k["aci"]))
	var n := maxi(2, ceili(a / deg_to_rad(7.5)))
	var koni := PackedVector2Array([g])
	for i in n + 1:
		koni.append(g + (k["yon"] as Vector2).rotated(lerpf(-a, a, float(i) / n)) * float(k["uzak"]) / cos(a / n))
	var kutu := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	return not Geometry2D.intersect_polygons(koni, kutu).is_empty()
