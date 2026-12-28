extends RefCounted
## Eski dünyada (World1453) kendi arazisi olan bölgenin kenar kuşağı. Dünyanın iri ızgarası (kuzey kıyı 40 m) bölgenin altında
## çukura iner ve ancak bir sonraki köşede normale döner: bölgenin arazisi bitince 5-20 m'lik uçurum, dibinde Haliç'in suyu
## vardı. Kuşak, bölgenin kenar yüksekliğinden dünyanın çizilen yüzeyine iner; yürünür.
##   load("res://scripts/level/kenar_kusagi.gd").kur(self, "springs", Rect2(x0, z0, en, boy), yükseklik, renk)
## alan: bölgenin kendi arazisi (yerel x, z). yükseklik(x, z) -> yerel y, renk(x, z, y, eğim). Bölgenin arazisi kurulurken çağrılır
## (Zemin yöresi aynı kalsın). Bölgenin yerel +z'si sudur. guney: Haliç'in güney kıyısındaki bölge (Eyüp) için kuşağın yan yan
## eni ({"bati", "dogu", "arka"}, metre); boşsa bölge kuzey kıyıdadır, en ızgaradan bulunur

const X0 := -2600.0
const X1 := -700.0
const Z0 := -2100.0
const Z1 := 900.0
const NX := 48
const NZ := 75
const EN_AZ := 46.0
const ALT := 0.12              # dünyanın yüzeyinin bu kadar altında biter
const BIN := 1.2               # bölgenin arazisinin altına bu kadar girer (ek yeri çatlamasın)


## Dünyanın kuzey kıyısının çizilen yüzeyi (dünya y), bölgenin altındaki çukur sayılmadan
static func dunya_y(wx: float, wz: float) -> float:
	return LowPoly.surface_y(wx, wz, X0, X1, Z0, Z1, NX, NZ, func(px: float, pz: float) -> float: return HornWorld.north_h(px, pz, true))


## Güney kıyının (surların dışı) çizilen yüzeyi (dünya y), bölgenin altındaki çukur sayılmadan
static func guney_y(wx: float, wz: float) -> float:
	if wz < 36.0:
		return SiegeField.ground(wx, wz, true)
	return LowPoly.surface_y(wx, wz, -SiegeField.EXT, SiegeField.EXT, 36.0, 900.0, 56, 36, func(px: float, pz: float) -> float: return SiegeField.ground(px, pz, true))


static func kur(parent: Node3D, bolge: String, alan: Rect2, yuk: Callable, renk: Callable, adim := 5.0, guney := {}) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var xf := World1453.region(bolge)
	var ters := xf.affine_inverse()
	var w := World1453.world_rect(xf, alan)
	# Dış kenar: bölgenin ötesindeki ilk çukursuz ızgara çizgisi
	var dx := (X1 - X0) / NX
	var dz := (Z1 - Z0) / NZ
	# (en az EN_AZ m: bölgenin sırtı dünyanınkinden 20 m yüksekse de yürünecek eğimde insin)
	var a := Vector2(minf(X0 + floorf((w.position.x - X0) / dx - 0.02) * dx - 1.0, w.position.x - EN_AZ), minf(Z0 + floorf((w.position.y - Z0) / dz - 0.02) * dz - 1.0, w.position.y - EN_AZ))
	var b := Vector2(maxf(X0 + ceilf((w.end.x - X0) / dx + 0.02) * dx + 1.0, w.end.x + EN_AZ), maxf(Z0 + ceilf((w.end.y - Z0) / dz + 0.02) * dz + 1.0, w.end.y + EN_AZ))
	var p := ters * Vector3(a.x, 0, a.y)
	var q := ters * Vector3(b.x, 0, b.y)
	var dis := Rect2(minf(p.x, q.x), minf(p.z, q.z), absf(q.x - p.x), absf(q.z - p.z))
	if not guney.is_empty():
		dis = Rect2(alan.position.x - float(guney["bati"]), alan.position.y - float(guney["arka"]), alan.size.x + float(guney["bati"]) + float(guney["dogu"]), 0.0)
	var su_uc := dis.end.y if guney.is_empty() else alan.end.y
	dis.size.y = alan.end.y - dis.position.y      # yerel +z kıyı ve su: orada kuşağı kıyı ayağı kapatır (aşağıda)
	HornWorld.kusak = World1453.world_rect(xf, dis)
	HornWorld.kusak_sahibi = parent.get_instance_id()
	var h := func(x: float, z: float) -> float:
		var kx := clampf(x, alan.position.x, alan.end.x)
		var kz := clampf(z, alan.position.y, alan.end.y)
		var g := maxf(absf(x - kx), absf(z - kz))
		if g <= 0.01:
			return float(yuk.call(x, z)) - 0.05      # bölgenin arazisinin altında (0,2 iken kenarda basamak kalıyor, arasından su görünüyordu)
		# Bu yanda kuşağın eni
		var en := 1.0
		if absf(x - kx) >= absf(z - kz):
			en = alan.position.x - dis.position.x if x < kx else dis.end.x - alan.end.x
		else:
			en = alan.position.y - dis.position.y if z < kz else dis.end.y - alan.end.y
		var wp := xf * Vector3(x, 0, z)
		var wy := (dunya_y(wp.x, wp.z) if guney.is_empty() else guney_y(wp.x, wp.z)) - xf.origin.y - ALT
		return lerpf(float(yuk.call(kx, kz)) - 0.04, wy, smoothstep(0.0, maxf(en - 1.0, 1.0), g))
	var c := func(x: float, z: float, y: float, s: float) -> Color:
		var kx := clampf(x, alan.position.x, alan.end.x)
		var kz := clampf(z, alan.position.y, alan.end.y)
		var g := maxf(absf(x - kx), absf(z - kz))
		var wp := xf * Vector3(x, 0, z)
		var dc := Color("5e6a3e").lerp(Color("7a7048"), (0.5 + 0.5 * sin(wp.x * 0.011 + wp.z * 0.007)) * 0.5)      # HornWorld'ün çimeni
		return (renk.call(x, z, y, s) as Color).lerp(dc, smoothstep(0.0, 30.0, g))
	# Kıyı ayağı: yan kuşağın su ucu suyun üstünde asılı bir levhaydı, altından yüzülüyordu; bölgenin kıyısı dünyanın kıyısına burada bağlanır
	var ha := func(x: float, z: float) -> float:
		var kx := clampf(x, alan.position.x, alan.end.x)
		var en := alan.position.x - dis.position.x if x < alan.get_center().x else dis.end.x - alan.end.x
		var wp := xf * Vector3(x, 0, z)
		return lerpf(float(yuk.call(kx, z)) - (0.04 if x != kx else 0.05), dunya_y(wp.x, wp.z) - xf.origin.y - ALT, smoothstep(0.0, maxf(en - 1.0, 1.0), absf(x - kx)))
	var ca := func(x: float, z: float, y: float, s: float) -> Color:
		var wp := xf * Vector3(x, 0, z)
		return (renk.call(x, z, y, s) as Color).lerp(Color("5e6a3e").lerp(Color("7a7048"), (0.5 + 0.5 * sin(wp.x * 0.011 + wp.z * 0.007)) * 0.5),
			smoothstep(0.0, 30.0, absf(x - clampf(x, alan.position.x, alan.end.x))) * smoothstep(0.2, 1.6, y + xf.origin.y - World1453.SEA_Y))
	for r: Rect2 in [Rect2(dis.position.x, dis.position.y, dis.size.x, alan.position.y - dis.position.y + BIN),
			Rect2(dis.position.x, alan.position.y + BIN, alan.position.x - dis.position.x + BIN, alan.size.y - BIN),
			Rect2(alan.end.x - BIN, alan.position.y + BIN, dis.end.x - alan.end.x + BIN, alan.size.y - BIN),
			Rect2(dis.position.x, alan.end.y, alan.position.x - dis.position.x + BIN, su_uc - alan.end.y),
			Rect2(alan.end.x - BIN, alan.end.y, dis.end.x - alan.end.x + BIN, su_uc - alan.end.y)]:
		if r.size.x < BIN + 0.5 or r.size.y < BIN + 0.5:
			continue
		# Bütünü suyun altındaysa kurulmaz (kıyının önü)
		var ust := -INF
		for i in 9:
			for j in 9:
				ust = maxf(ust, float((ha if r.position.y >= alan.end.y - 0.01 else h).call(r.position.x + r.size.x * i / 8.0, r.position.y + r.size.y * j / 8.0)))
		if ust + xf.origin.y < World1453.SEA_Y:
			continue
		LoadingScreen.nabiz("kenar_kusagi")
		var ayak := r.position.y >= alan.end.y - 0.01
		var t := LowPoly.terrain(r.position.x, r.end.x, r.position.y, r.end.y, maxi(3, ceili(r.size.x / adim)), maxi(3, ceili(r.size.y / adim)), ha if ayak else h, ca if ayak else c, 1.0)
		t.name = "KenarKusagi"
		parent.add_child(LowPoly.solid(t))
		out.append(t)
	return out
