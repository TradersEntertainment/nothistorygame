extends RefCounted
## AÇIK DÜNYA · GÜNÜN RENKLERİ: güneşin yüksekliğinden (derece) sahnenin ışığı, göğü, pusu. Yeni renk uydurulmaz: satırlar oyunun
## kendi gün tablosundan (Ist3dGun.KISI), gece ve şafak Night'tan, son rötuş Look'un modlarından gelir; aradaki saatler yumuşak karışır.
##   satir(y, sabah) → Array (sıra: AD) · karistir(a, b, k) · fark(a, b) / ekle(a, fark, k) · ayar(kd) renk eğrisi · gok_kip(y, sabah)

const Gun := preload("res://scripts/world/ist/ist3d_gun.gd")

## Sıra: güneş rengi, güneş gücü, ortam rengi, ortam gücü, pus rengi, gök tepesi, gök ufku, yer ufku, yer dibi, poz, pus yoğunluğu,
## gök eğrisi, yer eğrisi, doygunluk, karşıtlık, su rengi, su parıltısı
enum AD { GUNES, GUC, ORTAM, ORTAM_G, SIS, TEPE, UFUK, YER_UFUK, YER_DIP, POZ, SIS_Y, EGRI, YER_EGRI, DOYGUN, KARSIT, SU, SU_G }

const GECE_Y := -14.0
const OGLE_Y := 36.0

static var _aksam: Array = []      # [yükseklik, satır]…, küçükten büyüğe
static var _sabah: Array = []


static func _kur() -> void:
	var k: Dictionary = Gun.KISI
	var mod: Array = Look.MOODS["ottoman"]
	var g: Array = k["gece"]
	var gece := [g[0], g[1], g[2], g[3], g[4], g[5], g[6], g[7], Color("0a0d18"), 1.265, 0.008, 0.15, 0.02, 1.0, 1.08, Color(0.16, 0.22, 0.4), 0.5]
	# Alaca: güneş ufkun 5° altında. Tepe hâlâ lacivert, ufuk kül pembesi; gölge yok, eşya seçilir
	var alaca := [Color("c890a0"), 0.6, Color("7e86b0"), 0.52, Color("5a5672"), Color("26325e"), Color("a87078"), Color("5a4a5c"), Color("16141e"), 1.12, 0.0046, 0.14, 0.03, 1.04, 1.0,
		Color(0.34, 0.33, 0.48), 0.42]
	var alaca_s: Array = alaca.duplicate()
	alaca_s[AD.TEPE] = Color("2a3866")
	alaca_s[AD.UFUK] = Color("b48a8c")
	alaca_s[AD.SIS] = Color("625e78")
	var a: Array = k["aksam"]
	# Ortam gücü: isik.gd güneş 0,95'in üstündeyken ortamı 0,135'e çeker (ORTAM_GUC). Güneş batarken çekiş kalkınca ortam birden
	# parlamasın diye akşam ve şafak satırı zaten o parlaklıktadır (0,36 × rengin parlaklığı 0,43 ≈ 0,15)
	var aksam := [a[0], 1.3, a[2], 0.36, a[4], a[5], a[6], a[7], Color("3a2c2a"), 0.98, 0.0024, 0.14, 0.04, 1.08, 1.0, Color(0.56, 0.46, 0.5), 0.5]
	var safak: Array = aksam.duplicate()
	safak[AD.GUNES] = Color("ffa868")
	safak[AD.ORTAM] = Color("a49cae")
	safak[AD.ORTAM_G] = 0.42
	safak[AD.SIS] = Color("b09490")
	safak[AD.SU] = Color(0.5, 0.47, 0.6)
	safak[AD.SU_G] = 0.35
	var gunduz := _gunduz(k["gunduz"], mod, 0.0016, Color(0.6, 0.72, 0.8), 0.6)
	_aksam = [[GECE_Y, gece], [-5.0, alaca], [1.5, aksam], [14.0, _gunduz(k["ikindi"], mod, 0.0019, Color(0.6, 0.66, 0.7), 0.6)], [OGLE_Y, gunduz]]
	_sabah = [[GECE_Y, gece], [-6.0, alaca_s], [1.0, safak], [10.0, _gunduz(k["sabah"], mod, 0.0023, Color(0.58, 0.62, 0.7), 0.5)], [OGLE_Y, gunduz]]


## Gündüz satırı: bölümlerin göğü Look'tan sonra böyle görünür (Look.apply_env'in gündüz rötuşu)
static func _gunduz(s: Array, mod: Array, sis: float, su: Color, su_g: float) -> Array:
	var ufuk := (s[6] as Color).lerp(mod[3], 0.35).lightened(0.1)
	return [s[0], s[1], s[2], float(s[3]) * float(mod[7]), (s[4] as Color).lerp(mod[3], 0.5), (s[5] as Color).lerp(Color("3a78c8"), 0.3), ufuk, ufuk, Color("5a5040"),
		0.96, sis, 0.12, 0.05, 1.12, 1.0, su, su_g]


static func karistir(a: Array, b: Array, k: float) -> Array:
	var o: Array = []
	o.resize(a.size())
	for i in a.size():
		if i == AD.SIS_Y:
			o[i] = exp(lerpf(log(maxf(a[i], 1e-5)), log(maxf(b[i], 1e-5)), k))      # pus katlanarak değişir
		elif a[i] is Color:
			o[i] = (a[i] as Color).lerp(b[i], k)
		else:
			o[i] = lerpf(a[i], b[i], k)
	return o


static func satir(y: float, sabah: bool) -> Array:
	if _aksam.is_empty():
		_kur()
	var t := _sabah if sabah else _aksam
	if y <= float(t[0][0]):
		return (t[0][1] as Array).duplicate()
	for i in range(1, t.size()):
		if y < float(t[i][0]):
			var k := (y - float(t[i - 1][0])) / (float(t[i][0]) - float(t[i - 1][0]))
			return karistir(t[i - 1][1], t[i][1], lerpf(k, smoothstep(0.0, 1.0, k), 0.5))
	return (t[t.size() - 1][1] as Array).duplicate()


## Bulut örtüsünün rengi (göğe EKLENİR): gece soluk, alacada koyu mor, güneş ufuktayken pembe turuncu, gündüz ak
static func bulut(y: float, ufuk: Color) -> Color:
	var c := ufuk.lerp(Color.WHITE, 0.35 * smoothstep(1.0, 14.0, y))
	c = c.lerp(Color("ffa078"), 0.45 * smoothstep(-5.0, 0.0, y) * (1.0 - smoothstep(3.0, 12.0, y)))
	c.a = lerpf(0.18, 0.72, pow(smoothstep(-12.0, 6.0, y), 1.6))
	return c


static func fark(a: Array, b: Array) -> Array:      # a − b (pus: oran)
	var o: Array = []
	for i in a.size():
		if i == AD.SIS_Y:
			o.append(clampf(float(a[i]) / maxf(b[i], 1e-6), 0.01, 5.0))
		elif a[i] is Color:
			var x: Color = a[i]
			var z: Color = b[i]
			o.append(Vector3(x.r - z.r, x.g - z.g, x.b - z.b))
		else:
			o.append(float(a[i]) - float(b[i]))
	return o


## Bölümün kendi görünüşünü (fark) k payıyla ekler; pusun oranı hep durur (geniş manzaranın pusu incedir)
static func ekle(a: Array, f: Array, k: float) -> Array:
	for i in a.size():
		if i == AD.SIS_Y:
			a[i] = float(a[i]) * float(f[i])
		elif k <= 0.0:
			continue
		elif a[i] is Color:
			var c: Color = a[i]
			var v: Vector3 = f[i]
			a[i] = Color(clampf(c.r + v.x * k, 0.0, 1.0), clampf(c.g + v.y * k, 0.0, 1.0), clampf(c.b + v.z * k, 0.0, 1.0))
		else:
			a[i] = maxf(float(a[i]) + float(f[i]) * k, 0.0)
	return a


## Look._grade ile aynı eğri, tek Gradient üstünde (her adımda yeni doku kurulmaz). kd: 0 gece, 1 gündüz
static func ayar(g: Gradient, kd: float) -> void:
	var n: Array = Look.MOODS["night"]
	var d: Array = Look.MOODS["ottoman"]
	var s := (n[5] as Color).lerp(d[5], kd)
	var l := (n[6] as Color).lerp(d[6], kd)
	g.colors = PackedColorArray([Color(0, 0, 0).lerp(s, 0.1), Color(0.5, 0.5, 0.5).lerp(l.lerp(s, 0.5), 0.06), Color(1, 1, 1).lerp(l, 0.2)])


## Haliç göğünün (ist_gok.gdshader) iki komşu kipi ve payı: [kip, kip, k]
static func gok_kip(y: float, sabah: bool) -> Array:
	var t: Array = [[-10.0, "gece"], [1.0, "sabah" if sabah else "aksam"], [14.0, "sabah" if sabah else "ikindi"], [OGLE_Y, "gunduz"]]
	if y <= -10.0:
		return ["gece", "gece", 0.0]
	for i in range(1, t.size()):
		if y < float(t[i][0]):
			return [t[i - 1][1], t[i][1], smoothstep(0.0, 1.0, (y - float(t[i - 1][0])) / (float(t[i][0]) - float(t[i - 1][0])))]
	return ["gunduz", "gunduz", 0.0]
