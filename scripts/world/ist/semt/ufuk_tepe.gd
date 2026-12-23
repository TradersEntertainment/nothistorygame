extends RefCounted
## YEDİ TEPE (S3): eski dünyanın uzak silüetinde kutu ev ve yarım küre tepe yerine v2 şehrinin pişmiş kümeleri (siluet_eski.res).
## Sözleşme semt_eski.gd TEPE: Landmarks1453.skyline her tepe için çağırır, üçgenler onun birleşik ağına yazılır (tek çizim). class_name YOK.
## Anıtlar yazılmaz: onları skyline kendisi kurar. O gölgelendirici yüzün yönünü okumaz: ışık burada köşe rengine işlenir.
const AG := "res://assets/ist3d/s3/siluet_eski.res"
## SK_HILLS sırası → küme adı (sekizinci küme "pantokrator" ozel_siluet.gd eski()'dedir: skyline'da kendi tepesi yok)
const KUME := ["ayasofya", "konstantin", "tauri", "havariyun", "pammakaristos", "khora", "arkadius"]
const BUYUT := 1.3                     # Landmarks1453.SK_SHADER hill_amp: tepe parçasının yüksekliği orada bununla çarpılır
const ISIK := Vector3(0.10, 0.80, 0.59)
static var _dizi: Array = []
static var _kume: Array = []


static func tepe(k: MeshKit, no: int, dip: Vector3, _r: float, H: float, free: Callable) -> void:
	if _dizi.is_empty():
		if not ResourceLoader.exists(AG):
			push_error("SEMT EKSIK ufuk_tepe/siluet_eski")
			return
		var ag: ArrayMesh = load(AG)
		_dizi = ag.surface_get_arrays(0)
		_kume = ag.get_meta("kume")
	var m: Array = []
	for q: Array in _kume:
		if String(q[0]) == KUME[no]:
			m = q
	if m.is_empty():
		return
	var v: PackedVector3Array = _dizi[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = _dizi[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = _dizi[Mesh.ARRAY_COLOR]
	var ix: PackedInt32Array = _dizi[Mesh.ARRAY_INDEX]
	var kay := Vector3(dip.x - float(m[1]), 0.0, dip.z - float(m[3]))
	# Anıtın altındaki yükselme (Landmarks1453._sk_lift) H × hill_amp'tır: tepenin üstü ona yetişsin, anıt havada durmasın
	var ky := maxf(1.0, (H * BUYUT + 2.0) / float(m[10])) / BUYUT
	for i in range(int(m[6]), int(m[7]), 3):
		if i >= int(m[8]) and i < int(m[9]):
			continue
		var a := ix[i]
		var tur := int(c[a].a * 255.0 + 0.5) >> 5
		# dipten aşağıda kalan etek, oradaki gölgelendiricinin rampasında suyun üstüne çıkardı
		if maxf(v[a].y, maxf(v[ix[i + 1]].y, v[ix[i + 2]].y)) < dip.y + 1.5:
			continue
		if tur == 6 or not free.call(v[a].x + kay.x, v[a].z + kay.z, 6.0):
			continue
		for j: int in [a, ix[i + 2], ix[i + 1]]:             # MeshKit dıştan saat yönünün tersine dizer
			var p := v[j] + kay
			p.y = dip.y + (p.y - dip.y) * ky
			var q := c[j]
			var l := (0.62 + 0.46 * maxf(n[j].dot(ISIK), 0.0)) * (1.0 if tur == 4 else 0.62 + 0.38 * float(int(q.a * 255.0 + 0.5) & 31) / 31.0)
			k.v.append(p)
			k.n.append(n[j])
			k.c.append(Color(q.r * l, q.g * l, q.b * l))
