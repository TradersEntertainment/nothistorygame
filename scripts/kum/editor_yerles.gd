extends RefCounted
## KUM YERLEŞTİRME HESAPLARI: çizgi boyunca dizme, fırça serpme, uçlara yapışma, merdiveni duvara yaslama. Belgeye yazılacak yeri döndürür.
## Kurulum: Yerles.dizi(a, b, aralik) → [Vector3]  ·  Yerles.serp(rng, merkez, yari, n, dolu, aralik)  ·  Yerles.duvara_yasla(kum, p, enk)
## Ayarlar: YAPIS (uç yapışma uzaklığı m), MERDIVEN_ACI (derece), DUVAR_ARA (m)

const YAPIS := 1.6
const MERDIVEN_ACI := 17.0
const DUVAR_ARA := 6.0


## A'dan B'ye eşit aralıklı yerler (uçlar dahil; aralık tam sayı parçaya oturur)
static func dizi(a: Vector3, b: Vector3, aralik: float) -> Array:
	var n := maxi(int(round(a.distance_to(b) / maxf(aralik, 0.2))), 1)
	var out: Array = []
	for i in n + 1:
		out.append(a.lerp(b, float(i) / n))
	return out


## Fırça: dairede n rastgele yer; birbirine ve `dolu` listesine `aralik`tan yakın olan atılır
static func serp(rng: RandomNumberGenerator, m: Vector3, yari: float, n: int, dolu: Array, aralik: float) -> Array:
	var out: Array = []
	for i in n * 4:
		if out.size() >= n:
			break
		var r := yari * sqrt(rng.randf())
		var t := rng.randf() * TAU
		var p := m + Vector3(cos(t) * r, 0, sin(t) * r)
		var bos := true
		for q: Vector3 in dolu + out:
			if Vector2(q.x - p.x, q.z - p.z).length() < aralik:
				bos = false
				break
		if bos:
			out.append(p)
	return out


## Çizgi ucu yakındaki başka bir çizginin ucuna yapışır (sur sura, siper sura). haric: kendi kimliği
static func uca_yapis(belge: KumBelge, p: Vector3, haric := "") -> Vector3:
	var en := YAPIS
	var out := p
	for v: Dictionary in belge.varliklar:
		if not v.has("uc") or String(v["kimlik"]) == haric:
			continue
		for u: Vector3 in [v["konum"], v["uc"]]:
			var d := Vector2(u.x - p.x, u.z - p.z).length()
			if d < en:
				en = d
				out = Vector3(u.x, p.y, u.z)
	return out


## Çizginin öteki ucu kaydın adımına oturur
static func uc_oturt(kayit: String, a: Vector3, b: Vector3) -> Vector3:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var yon := d.normalized() if d.length() > 0.01 else Vector3.RIGHT
	return KumBelge.yuv_v3(Vector3(a.x, 0, a.z) + yon * KumKatalog.boy_oturt(kayit, d.length()))


## Yakındaki dik yüzeye merdiven yaslar. Döner {} (duvar yok) ya da {konum, yaw, ayar: {boy, egim}}
static func duvara_yasla(kum: KumSahne, p: Vector3, haric: RID = RID()) -> Dictionary:
	var uzay := kum.get_world_3d().direct_space_state
	var y0 := kum.zemin_y(p.x, p.z)
	var en := DUVAR_ARA
	var nokta := Vector3.ZERO
	var dik := Vector3.ZERO
	for i in 24:
		var yon := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 24.0)
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, y0 + 1.6, p.z), Vector3(p.x, y0 + 1.6, p.z) + yon * DUVAR_ARA, 1)
		if haric.is_valid():
			q.exclude = [haric]
		var h := uzay.intersect_ray(q)
		if h.is_empty() or absf((h["normal"] as Vector3).y) > 0.35:
			continue
		var d := Vector2((h["position"] as Vector3).x - p.x, (h["position"] as Vector3).z - p.z).length()
		if d < en:
			en = d
			nokta = h["position"]
			dik = (Vector3(1, 0, 1) * (h["normal"] as Vector3)).normalized()
	if dik == Vector3.ZERO:
		return {}
	# Duvarın tepesi: yüzün 0,5 m içinden aşağı ışın
	var ust := nokta - dik * 0.5
	var t := uzay.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(ust.x, y0 + 40.0, ust.z), Vector3(ust.x, y0, ust.z), 1))
	if t.is_empty():
		return {}
	var yuk := (t["position"] as Vector3).y - y0
	if yuk < 1.5:
		return {}
	var aci := deg_to_rad(MERDIVEN_ACI)
	var boy := clampf((yuk + 0.7) / cos(aci), 3.0, 16.0)
	var ayak := nokta + dik * (minf(yuk, boy * cos(aci)) * tan(aci) + 0.08)
	return {"konum": KumBelge.yuv_v3(Vector3(ayak.x, 0, ayak.z)), "yaw": KumBelge.yuv_aci(rad_to_deg(atan2(dik.x, dik.z))),
		"ayar": {"boy": snappedf(boy, 0.1), "egim": MERDIVEN_ACI}}
