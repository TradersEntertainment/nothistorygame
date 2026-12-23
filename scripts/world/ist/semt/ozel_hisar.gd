extends RefCounted
## Boğaz'ın iki hisarının v2 şehrindeki silueti (uçuş sınırından ~2.260 m; oyuncu varamaz, çarpışma yok). Yakını yalnız 33o'dadır (ozel_bogazkesen.gd).
## Zemin, patika, ağaç: ozel_koy_veri.gd "rumeli_hisari" / "anadolu_hisari"; burada yalnız kule ve sur. (u, v) oyun metresi, v kıyıdan içeri.
const DUNYA := "yok"                  # kurucu; ozel_rumeli_hisari.gd ve ozel_anadolu_hisari.gd çağırır
const S3 := preload("res://scripts/world/ist/semt/ozel_s3.gd")
const Koy := preload("res://scripts/world/ist/semt/ozel_koy.gd")
const Veri := preload("res://scripts/world/ist/semt/ozel_koy_veri.gd")
const RUMELI := ["rumeli_kule", "rumeli_bas_bitmis", "rumeli_sur", "rumeli_kapi"]
const ANADOLU := ["galata_sur_kule", "galata_sur_dilim"]


## Aynı parçanın örnekleri tek toplu ağda (kademe 1: bütün hisar ~12 bin üçgen, 4 çizim)
class Yigin:
	var x := {}
	func ko(ad: String, xf: Transform3D) -> void:
		if not x.has(ad):
			x[ad] = []
		x[ad].append(xf)
	func diz(kok: Node3D) -> void:
		for ad: String in x:
			S3.coklu(kok, "Hisar_" + ad, S3.k().call("ag", ad, 1), x[ad], [], [], 0.0, 0.0, true)


static func _p(c: Koy.Cerceve, a: float, b: float, dy := 0.0) -> Vector3:
	var p := c.yer(a, b)
	return Vector3(p.x, c.yuk(p) + dy, p.y)


## a → b arası sur: dışı yürüyüşün sağında (yerel −z). boy: parçanın eni; ek: yamaçta alta konan ikinci sıra (gömük eteği kısa parça)
static func _sur(y: Yigin, c: Koy.Cerceve, ad: String, a: Vector2, b: Vector2, boy: float, dy := 0.0, ek := 0.0, kapi := -1, kapi_ad := "") -> void:
	var p := _p(c, b.x, b.y)            # parçanın ön yüzü yerel −z: b'den a'ya dizilir
	var q := _p(c, a.x, a.y)
	var d := Vector2(q.x - p.x, q.z - p.z)
	var n := maxi(roundi(d.length() / boy), 1)
	var yon := d.normalized()
	var B := Basis(Vector3.UP, atan2(-yon.y, yon.x)) * Basis.from_scale(Vector3(d.length() / (n * boy), 1, 1))
	for i in n:
		var o := Vector2(p.x, p.z) + d * ((i + 0.5) / n)
		var hy := c.yuk(o)
		y.ko(kapi_ad if i == kapi else ad, Transform3D(B, Vector3(o.x, hy + dy, o.y)))
		if ek > 0.0:
			y.ko(ad, Transform3D(B, Vector3(o.x, hy + dy - ek, o.y)))


static func _kule(y: Yigin, c: Koy.Cerceve, a: float, b: float, ol: float, kat: int, bas: String) -> void:
	var o := _p(c, a, b)
	var B := Basis(Vector3.UP, atan2(c.v.x, c.v.y)) * Basis.from_scale(Vector3.ONE * ol)
	for i in kat:
		y.ko("rumeli_kule", Transform3D(B, o + Vector3.UP * (11.0 * ol * i)))
	if bas != "":
		y.ko(bas, Transform3D(B, o + Vector3.UP * (11.0 * ol * kat)))


## 1452: Halil Paşa kıyıda, Saruca kuzey sırtta (en yükseği), Zağanos güney sırtta; önünde topların alçak hisarpeçesi
static func rumeli(ana: Node3D) -> void:
	if not S3.tam(RUMELI):
		return
	var c := Koy.Cerceve.new(Veri.KOY["rumeli_hisari"])
	var kok := Node3D.new()
	kok.name = "S3RumeliHisari"
	ana.add_child(kok)
	var y := Yigin.new()
	_kule(y, c, 0.0, 15.0, 1.0, 2, "rumeli_bas_bitmis")
	_kule(y, c, -46.0, 66.0, 1.0, 2, "rumeli_bas_bitmis")
	_kule(y, c, 48.0, 56.0, 1.08, 2, "rumeli_bas_bitmis")
	var kose := {"k": Vector2(-44, 13), "g": Vector2(46, 13)}
	for q: Vector2 in kose.values() + [Vector2(2, 63)]:
		_kule(y, c, q.x, q.y, 0.5, 2, "")
	# dışarısı sağda: kıyı surunda kuzeyden güneye değil, güneyden kuzeye yürünür (dış yüz denize)
	_sur(y, c, "rumeli_sur", Vector2(46, 13), Vector2(8, 13), 7.0, 0.0, 0.0, 2, "rumeli_kapi")
	_sur(y, c, "rumeli_sur", Vector2(-8, 13), Vector2(-44, 13), 7.0)
	_sur(y, c, "rumeli_sur", Vector2(-44, 13), Vector2(-46, 58), 7.0)
	_sur(y, c, "rumeli_sur", Vector2(-38, 65), Vector2(40, 58), 7.0)
	_sur(y, c, "rumeli_sur", Vector2(48, 48), Vector2(46, 13), 7.0)
	_sur(y, c, "rumeli_sur", Vector2(26, 4), Vector2(-26, 4), 7.0, -5.2)
	y.diz(kok)
	S3.isaretle(kok)


## 1394: tek kare iç kule, çevresinde alçak dış sur ve köşe kuleleri; koyu, eski taş
static func anadolu(ana: Node3D) -> void:
	var tek: bool = S3.k() != null and S3.k().call("var_mi", "anadolu_hisari")            # P17'nin tek parçası gelince o konur
	if not tek and not S3.tam(ANADOLU):
		return
	var c := Koy.Cerceve.new(Veri.KOY["anadolu_hisari"])
	var kok := Node3D.new()
	kok.name = "S3AnadoluHisari"
	ana.add_child(kok)
	if tek:
		S3.anit(kok, "anadolu_hisari", Transform3D(Basis(Vector3.UP, atan2(c.v.x, c.v.y)), _p(c, 0, 22, -0.8)), 60.0, 900.0)
		S3.isaretle(kok)
		return
	var y := Yigin.new()
	var B := Basis(Vector3.UP, atan2(c.v.x, c.v.y))
	y.ko("galata_sur_kule", Transform3D(B * Basis.from_scale(Vector3.ONE * 1.55), _p(c, 0, 23, -1.0)))
	for q: Vector2 in [Vector2(-25, 9), Vector2(25, 9), Vector2(-25, 34), Vector2(25, 34)]:
		var o := _p(c, q.x, q.y, -0.6)
		y.ko("galata_sur_kule", Transform3D(B if q.y < 20.0 else B.rotated(Vector3.UP, PI), o))
	_sur(y, c, "galata_sur_dilim", Vector2(25, 9), Vector2(-25, 9), 12.0, 0.0, 5.0)
	_sur(y, c, "galata_sur_dilim", Vector2(-25, 34), Vector2(25, 34), 12.0, 0.0, 5.0)
	_sur(y, c, "galata_sur_dilim", Vector2(-25, 9), Vector2(-25, 34), 12.0, 0.0, 5.0)
	_sur(y, c, "galata_sur_dilim", Vector2(25, 34), Vector2(25, 9), 12.0, 0.0, 5.0)
	y.diz(kok)
	S3.isaretle(kok)
