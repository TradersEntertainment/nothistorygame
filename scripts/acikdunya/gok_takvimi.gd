extends RefCounted
## AÇIK DÜNYA · GÖK TAKVİMİ: 1453'te (Jülyen takvimi) Konstantinopolis'in gerçek göğü. Güneşin ve ayın yeri, ayın evresi, kısmi
## tutulma (22 Mayıs), doğuş ve batış, yıldızların dönüşü. Saf hesap: sahneye, oyuna ve ekrana bağlı değildir.
##   gun(29, 5) → takvim günü (tam sayı) · saat: 0–24, yerin kendi güneş saati (ortalama)
##   gok(gun, saat) → {gunes, ay (dünya yönü, kuzey −Z doğu +X), gunes_y, ay_y (derece), evre 0–1, buyuyor, tutulma 0–1.., golge}
##   dogus_batis(gun) → [doğuş, batış] · dondur(gun, saat) → yıldız küresinin Basis'i · BOLUM: bölümün günü ve saati
## Kaynak: Meeus, Astronomical Algorithms, 25, 47 ve 54. bölümlerin kısaltılmış dizileri (ay ≈ 0,01°, tutulma ≈ 1 dk).

const ENLEM := 41.01
const BOYLAM := 28.97
const DT_SN := 250.0            # 1453'te yer saati ile düzgün saat arasındaki fark (sn)

## Başka yer, başka yıl: yer_ayarla(self, 50.68, 4.41, {"yil": 1815, "gregoryen": true, "dt_sn": 12.0}). Gök hesabı aynen çalışır.
## Kuran düğüm ağaçtan çıkınca yukarıdaki değerlere döner.
static var yer_enlem := ENLEM
static var yer_boylam := BOYLAM
static var yer_dt := DT_SN
static var satir_yili := 1453          # BOLUM satırlarının yılı (satırda dördüncü sayı varsa o)
static var gregoryen := false          # BOLUM satırlarının takvimi (1582'den sonra batıda Gregoryen)
static var _sahip := 0


static func yer_ayarla(sahip: Node, p_enlem: float, p_boylam: float, ek := {}) -> void:
	yer_enlem = p_enlem
	yer_boylam = p_boylam
	yer_dt = float(ek.get("dt_sn", DT_SN))
	satir_yili = int(ek.get("yil", 1453))
	gregoryen = bool(ek.get("gregoryen", false))
	_db.clear()
	_sahip = sahip.get_instance_id()
	sahip.tree_exiting.connect(_yer_birak.bind(_sahip), CONNECT_ONE_SHOT)


static func _yer_birak(kim: int) -> void:
	if kim == _sahip:
		yer_enlem = ENLEM
		yer_boylam = BOYLAM
		yer_dt = DT_SN
		satir_yili = 1453
		gregoryen = false
		_db.clear()
		_sahip = 0
const AY_AD := ["", "Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]

## Bölümün AÇILIŞ günü ve saati: kartında yazan (UI_CH*_SUB) ve kurduğu ışık. Söz saate, güneşin yüksekliğiyle çevrildi: 29 (güneş 34°,
## öğleden sonra) 15.30, 32o ve 31o (güneş 48°, sabah) 9.00. 38o gece 1.30'da açılır, öğlen biter (SON). [gün, ay, saat]; 1453
const BOLUM := {
	"2": [22, 4, 8.5], "4": [22, 4, 23.5], "6": [23, 4, 8.5], "7": [24, 4, 12.0], "8y": [25, 4, 5.0], "9": [25, 4, 8.0],
	"10b": [25, 4, 11.0], "10a": [25, 4, 13.0], "10g": [25, 4, 13.0], "10l": [25, 4, 19.5], "10h": [25, 4, 14.0], "10z": [25, 4, 14.0],
	"10": [25, 4, 15.5], "11": [25, 4, 22.0], "12": [26, 4, 8.0], "12b": [26, 4, 18.4], "13": [26, 4, 12.5], "16": [26, 4, 13.0],
	"28o": [6, 4, 10.0], "42b": [7, 4, 8.0], "36b": [9, 4, 4.2], "41o": [17, 4, 15.0], "37o": [18, 4, 22.0], "29": [20, 4, 15.5],
	"29o": [20, 4, 14.5], "17": [28, 4, 2.8], "17o": [28, 4, 2.8], "18": [1, 5, 10.0], "18b": [2, 5, 12.0], "19": [3, 5, 23.9],
	"19o": [3, 5, 23.0], "20": [7, 5, 22.5], "20o": [7, 5, 13.0], "30": [12, 5, 23.9], "30o": [12, 5, 23.9], "21": [16, 5, 23.0],
	"21o": [16, 5, 23.0], "22o": [17, 5, 22.0], "22": [18, 5, 4.6], "23": [21, 5, 11.0], "24o": [22, 5, 20.0], "24": [24, 5, 11.0],
	"43o": [25, 5, 15.0], "44b": [26, 5, 10.0], "25": [27, 5, 21.5], "32o": [28, 5, 9.0], "26": [29, 5, 1.5], "26o": [29, 5, 1.5],
	"38o": [29, 5, 1.5], "39o": [29, 5, 19.0], "31o": [30, 5, 9.0], "27": [1, 6, 15.0],
}
## Açılışından çok sonra biten bölümlerin SON günü ve saati (oyuncu serbest kaldığında gök budur); yazmayan bölüm açıldığı saatte biter
const SON := {"24o": [25, 5, 8.0], "38o": [29, 5, 12.0], "32o": [28, 5, 21.0], "31o": [1, 6, 13.0], "43o": [25, 5, 17.0]}

# Ay dizileri: D, M, M', F çarpanları, boylam (1e-6°), uzaklık (m)
const _LR := [
	[0, 0, 1, 0, 6288774, -20905355], [2, 0, -1, 0, 1274027, -3699111], [2, 0, 0, 0, 658314, -2955968], [0, 0, 2, 0, 213618, -569925],
	[0, 1, 0, 0, -185116, 48888], [0, 0, 0, 2, -114332, -3149], [2, 0, -2, 0, 58793, 246158], [2, -1, -1, 0, 57066, -152138],
	[2, 0, 1, 0, 53322, -170733], [2, -1, 0, 0, 45758, -204586], [0, 1, -1, 0, -40923, -129620], [1, 0, 0, 0, -34720, 108743],
	[0, 1, 1, 0, -30383, 104755], [2, 0, 0, -2, 15327, 10321], [0, 0, 1, 2, -12528, 0], [0, 0, 1, -2, 10980, 79661],
	[4, 0, -1, 0, 10675, -34782], [0, 0, 3, 0, 10034, -23210], [4, 0, -2, 0, 8548, -21636], [2, 1, -1, 0, -7888, 24208],
	[2, 1, 0, 0, -6766, 30824], [1, 0, -1, 0, -5163, -8379], [1, 1, 0, 0, 4987, -16675], [2, -1, 1, 0, 4036, -12831],
	[2, 0, 2, 0, 3994, -10445], [4, 0, 0, 0, 3861, -11650]]
const _B := [
	[0, 0, 0, 1, 5128122], [0, 0, 1, 1, 280602], [0, 0, 1, -1, 277693], [2, 0, 0, -1, 173237], [2, 0, -1, 1, 55413], [2, 0, -1, -1, 46271],
	[2, 0, 0, 1, 32573], [0, 0, 2, 1, 17198], [2, 0, 1, -1, 9266], [0, 0, 2, -1, 8822], [2, -1, 0, -1, 8216], [2, 0, -2, -1, 4324],
	[2, 0, 1, 1, 4200]]


# ------------------------------------------------------------------ takvim

## Jülyen takvimindeki günün sıra sayısı (Jülyen gün numarası, öğlen)
static func gun(g: int, ay: int, yil := 1453) -> int:
	@warning_ignore("integer_division")
	var a := (14 - ay) / 12
	var y := yil + 4800 - a
	var m := ay + 12 * a - 3
	@warning_ignore("integer_division")
	return g + (153 * m + 2) / 5 + 365 * y + y / 4 - 32083


## Gregoryen takvimindeki günün sıra sayısı (15 Ekim 1582'den sonrası; 18 Haziran 1815 → 2384143)
static func gun_gregoryen(g: int, ay: int, p_yil: int) -> int:
	@warning_ignore("integer_division")
	var a := (14 - ay) / 12
	var y := p_yil + 4800 - a
	var m := ay + 12 * a - 3
	@warning_ignore("integer_division")
	return g + (153 * m + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045


## Sıra sayısı → [gün, ay, yıl] (Gregoryen takvimi)
@warning_ignore("integer_division")
static func tarih_gregoryen(j: int) -> Array:
	var a := j + 32044
	var b := (4 * a + 3) / 146097
	var c := a - 146097 * b / 4
	var d := (4 * c + 3) / 1461
	var e := c - 1461 * d / 4
	var m := (5 * e + 2) / 153
	return [e - (153 * m + 2) / 5 + 1, m + 3 - 12 * (m / 10), 100 * b + d - 4800 + m / 10]


## Bölüm satırının [gün, ay, saat, yıl?] takvim günü: yerin takvimiyle
static func satir_gunu(v: Array) -> int:
	var y: int = v[3] if v.size() > 3 else satir_yili
	return gun_gregoryen(v[0], v[1], y) if gregoryen else gun(v[0], v[1], y)


## Sıra sayısı → [gün, ay, yıl] (Jülyen takvimi)
@warning_ignore("integer_division")
static func tarih(j: int) -> Array:
	var c := j + 32082
	var d := (4 * c + 3) / 1461
	var e := c - 1461 * d / 4
	var m := (5 * e + 2) / 153
	return [e - (153 * m + 2) / 5 + 1, m + 3 - 12 * (m / 10), d - 4800 + m / 10]


static func tarih_yazi(j: int) -> String:
	var t := tarih_gregoryen(j) if gregoryen else tarih(j)
	return "%d %s %d" % [t[0], AY_AD[t[1]], t[2]]


const BolumBilgisi := preload("res://scripts/veri/bolum_bilgisi.gd")


## Bölümün [gün, ay, saat] satırı; bilinmiyorsa []. Önce bölümün kendi bilgisi (veri/bolum_bilgisi.gd "gun", "gun_son"), sonra BOLUM ve SON
static func satir(b: String, son := false) -> Array:
	var v: Array = BolumBilgisi.yoldan("chapter" + b, "gun", BOLUM.get(b, []))
	return BolumBilgisi.yoldan("chapter" + b, "gun_son", SON.get(b, v)) if son and not v.is_empty() else v


## Bölümün [takvim günü, saati]; bilinmiyorsa []. son: bölümün bittiği an
static func bolum_vakti(b: String, son := false) -> Array:
	var v := satir(b, son)
	return [satir_gunu(v), float(v[2])] if not v.is_empty() else []


# ------------------------------------------------------------------ gök

static func _jc(j: int, saat: float) -> float:      # Jülyen yüzyılı (evrensel saat)
	return (float(j) - 2451545.5 + (saat - yer_boylam / 15.0) / 24.0) / 36525.0


## Yerin yıldız saati (derece)
static func yildiz_saati(j: int, saat: float) -> float:
	var d := float(j) - 2451545.5 + (saat - yer_boylam / 15.0) / 24.0
	return fposmod(280.46061837 + 360.98564736629 * d + yer_boylam, 360.0)


## Yıldız küresi: ekvator takımından (x ilkbahar noktası, z gök kutbu) dünyaya (kuzey −Z, doğu +X, yukarı +Y)
static func dondur(j: int, saat: float) -> Basis:
	return _dondur(yildiz_saati(j, saat))


static func _dondur(ys: float) -> Basis:
	var t := deg_to_rad(ys)
	var f := deg_to_rad(yer_enlem)
	var sf := sin(f)
	var cf := cos(f)
	# sütunlar: ekvatorun üç ekseninin (doğu, yukarı, −kuzey) karşılığı
	return Basis(Vector3(-sin(t), cf * cos(t), sf * cos(t)), Vector3(cos(t), cf * sin(t), sf * sin(t)), Vector3(0.0, sf, -cf))


static func _ekv(boylam: float, enlem: float, eg: float) -> Vector3:      # tutulum (derece) → ekvator birim yönü
	var l := deg_to_rad(boylam)
	var b := deg_to_rad(enlem)
	var y := cos(b) * sin(l)
	var z := sin(b)
	return Vector3(cos(b) * cos(l), y * cos(eg) - z * sin(eg), y * sin(eg) + z * cos(eg))


## Güneşin boylamı (derece) ve uzaklığı (yer-güneş birimi)
static func _gunes(t: float) -> Vector2:
	var m := deg_to_rad(fposmod(357.52911 + 35999.05029 * t, 360.0))
	var c := (1.914602 - 0.004817 * t) * sin(m) + 0.019993 * sin(2.0 * m) + 0.000289 * sin(3.0 * m)
	var e := 0.016708634 - 0.000042037 * t
	return Vector2(fposmod(280.46646 + 36000.76983 * t + 0.0003032 * t * t + c - 0.00569, 360.0), (1.0 - e * e) / (1.0 + e * cos(m + deg_to_rad(c))))


## Ayın boylamı, enlemi (derece) ve uzaklığı (km)
static func _ay(t: float) -> Vector3:
	var d := deg_to_rad(fposmod(297.8501921 + 445267.1114034 * t - 0.0018819 * t * t, 360.0))
	var m := deg_to_rad(fposmod(357.5291092 + 35999.0502909 * t, 360.0))
	var n := deg_to_rad(fposmod(134.9633964 + 477198.8675055 * t + 0.0087414 * t * t, 360.0))
	var f := deg_to_rad(fposmod(93.272095 + 483202.0175233 * t - 0.0036539 * t * t, 360.0))
	var l := 0.0
	var r := 0.0
	var b := 0.0
	for a: Array in _LR:
		var x: float = a[0] * d + a[1] * m + a[2] * n + a[3] * f
		l += a[4] * sin(x)
		r += a[5] * cos(x)
	for a: Array in _B:
		b += a[4] * sin(a[0] * d + a[1] * m + a[2] * n + a[3] * f)
	return Vector3(218.3164477 + 481267.88123421 * t - 0.0015786 * t * t + l * 1e-6, b * 1e-6, 385000.56 + r * 1e-3)


## Göğün o anki hâli. Yönler dünya takımında (kuzey −Z, doğu +X). golge: yerin gölgesinin ay yüzündeki yeri (ay yarıçapı biriminde,
## dünya yönü) — tutulma yokken uzaktadır. tutulma: gölgeye giren çap payı (0 yok, 1 tam)
static func gok(j: int, saat: float) -> Dictionary:
	var t := _jc(j, saat)
	var td := t + yer_dt / 86400.0 / 36525.0
	var eg := deg_to_rad(23.439291 - 0.0130042 * t)
	var gu := _gunes(td)
	var ay := _ay(td)
	var don := dondur(j, saat)
	var g := don * _ekv(gu.x, 0.0, eg)
	var a := don * _ekv(ay.x, ay.y, eg)
	var par := asin(6378.14 / ay.z)                       # ayın ufuk ıraklık açısı
	var goz := (a / sin(par) - Vector3.UP).normalized()   # yer yüzünden bakınca ay ~1° alçakta
	var c := cos(deg_to_rad(ay.y)) * cos(deg_to_rad(ay.x - gu.x))
	var yari := 0.2725 * par
	var golge_r := 1.02 * (0.99834 * par - deg_to_rad(0.2666) / gu.y)
	var ara := (-g).angle_to(a)
	var o := {"gunes": g, "ay": goz, "gunes_y": rad_to_deg(asin(clampf(g.y, -1.0, 1.0))), "ay_y": rad_to_deg(asin(clampf(goz.y, -1.0, 1.0))),
		"evre": (1.0 - c) * 0.5, "buyuyor": sin(deg_to_rad(ay.x - gu.x)) > 0.0,
		"tutulma": clampf((golge_r + yari - ara) / (2.0 * yari), 0.0, 2.0), "golge": (-g - a) / yari, "golge_r": golge_r / yari}
	return o


static func gunes_y(j: int, saat: float) -> float:
	var t := _jc(j, saat)
	return rad_to_deg(asin((dondur(j, saat) * _ekv(_gunes(t).x, 0.0, deg_to_rad(23.439291 - 0.0130042 * t))).y))


static var _db := {}

## Güneşin doğduğu ve battığı saat (üst kenarı ufukta)
static func dogus_batis(j: int) -> Array:
	if _db.has(j):
		return _db[j]
	var r: Array = []
	for u: Array in [[2.0, 11.0], [13.0, 23.0]]:
		var a: float = u[0]
		var b: float = u[1]
		for i in 14:
			var o := (a + b) * 0.5
			if (gunes_y(j, o) > -0.83) == (u[0] < 12.0):
				b = o
			else:
				a = o
		r.append((a + b) * 0.5)
	_db[j] = r
	return r


## Günün dilimi: "gece" "safak" "sabah" "ogle" "ikindi" "aksam" "alaca"
static func dilim(saat: float, y: float) -> String:
	if y < -9.0:
		return "gece"
	if saat < 12.0:
		return "safak" if y < 1.5 else ("sabah" if y < 32.0 else "ogle")
	return "ogle" if y > 42.0 else ("ikindi" if y > 9.0 else ("aksam" if y > -0.83 else "alaca"))


# ------------------------------------------------------------------ yıldızlar

## Göz alan yıldızlar (J2000): sağ açıklık (saat), dik açıklık (derece), kadir. Büyük ve Küçük Ayı, Kraliçe, Kuğu, Çalgı, Kartal, Çoban,
## Kuzey Tacı, Aslan, Başak, Akrep, Karga ve ilkbahar akşamının öbür parlakları.
const YILDIZ := [
	11.062, 61.75, 1.79, 11.031, 56.38, 2.37, 11.897, 53.69, 2.44, 12.257, 57.03, 3.31, 12.9, 55.96, 1.77, 13.399, 54.93, 2.23, 13.792, 49.31, 1.86,
	2.53, 89.26, 1.98, 14.845, 74.16, 2.08, 15.345, 71.83, 3.05, 17.537, 86.59, 4.35, 16.766, 82.04, 4.2, 15.734, 77.79, 4.3, 16.292, 75.76, 4.95,
	0.675, 56.54, 2.23, 0.153, 59.15, 2.27, 0.945, 60.72, 2.47, 1.43, 60.24, 2.68, 1.907, 63.67, 3.37,
	20.69, 45.28, 1.25, 20.37, 40.26, 2.23, 20.77, 33.97, 2.46, 19.75, 45.13, 2.87, 19.512, 27.96, 3.08,
	18.616, 38.78, 0.03, 18.835, 33.36, 3.5, 18.982, 32.69, 3.24, 19.846, 8.87, 0.77, 19.771, 10.61, 2.72, 19.922, 6.41, 3.71,
	14.261, 19.18, -0.05, 14.75, 27.07, 2.37, 13.911, 18.4, 2.68, 14.535, 38.31, 3.03, 15.032, 40.39, 3.5, 15.258, 33.31, 3.47, 15.578, 26.71, 2.23,
	10.139, 11.97, 1.35, 11.818, 14.57, 2.14, 10.333, 19.84, 2.0, 11.235, 20.52, 2.56, 11.237, 15.43, 3.33, 10.122, 16.76, 3.5, 10.278, 23.42, 3.4, 9.764, 23.77, 2.97,
	13.42, -11.16, 0.98, 13.036, 10.96, 2.83, 12.694, -1.45, 2.74, 12.263, -17.54, 2.59, 12.573, -23.4, 2.65, 12.498, -16.52, 2.95, 12.169, -22.62, 3.0, 9.46, -8.66, 1.98,
	16.49, -26.43, 1.0, 16.006, -22.62, 2.32, 16.091, -19.81, 2.62, 15.981, -26.11, 2.89, 16.353, -25.59, 2.88, 16.598, -28.22, 2.82, 16.836, -34.29, 2.29, 17.56, -37.1, 1.63,
	17.582, 12.56, 2.08, 5.278, 46.0, 0.08, 7.755, 28.03, 1.14, 7.577, 31.89, 1.58, 7.655, 5.22, 0.34, 6.752, -16.72, -1.46, 5.919, 7.41, 0.5, 5.242, -8.2, 0.13,
	4.599, 16.51, 0.85, 22.961, -29.62, 1.16, 23.063, 28.08, 2.42, 23.079, 15.21, 2.49, 0.22, 15.18, 2.83, 0.14, 29.09, 2.06]


## [ekvator birim yönü, kadir] listesi; gök kutbunun 1453'teki yerine göre (Kutup Yıldızı kutba ~4° uzaktı)
static func yildizlar() -> Array:
	var T := -5.466
	var ze := deg_to_rad(0.6406161 * T)
	var te := deg_to_rad(0.556753 * T)
	var out: Array = []
	for i in range(0, YILDIZ.size(), 3):
		var ra := deg_to_rad(float(YILDIZ[i]) * 15.0) + ze
		var de := deg_to_rad(float(YILDIZ[i + 1]))
		var a := cos(de) * sin(ra)
		var b := cos(te) * cos(de) * cos(ra) - sin(te) * sin(de)
		var c := sin(te) * cos(de) * cos(ra) + cos(te) * sin(de)
		var r2 := atan2(a, b) + ze
		var u := sqrt(maxf(1.0 - c * c, 0.0))
		out.append([Vector3(u * cos(r2), u * sin(r2), c), float(YILDIZ[i + 2])])
	return out
