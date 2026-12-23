extends RefCounted
## S2 sur giydirici: bir kutunun ya da sur koşusunun yüzünü P16 modülleriyle (3,1 × 3,0 m) örer. Yalnız çizim: çarpışma eski surun.
##   var s := Sur.new(tohum); s.yuz(cerceve, en, boy, {...}); s.kutu(...); s.dizim → SemtKur.diz(kok, s.dizim)
## Yüz çerçevesi: başlangıç yüzün dibinin ORTASI, +x yüz boyunca, +y yukarı, +z dışarı. Modüllerin yeri P16'nın kendi dizimidir (cikti/dizim_kapi_*.json).

const SEMT := "Haliç suru"
const PARCA := ["kiyi_yuz31_a", "kiyi_yuz31_b", "kiyi_yuz31_c", "kiyi_yuz31_m", "kiyi_dip31_a", "kiyi_dip31_b", "kiyi_kose30_a", "kiyi_kose30_b",
	"kiyi_silme31", "kiyi_etek31", "kiyi_ust31", "kiyi_dis15_a", "kiyi_dis15_b", "kiyi_dis15_c", "kiyi_kapi_tek", "kiyi_kapi_uclu", "kiyi_kapi_mermer",
	"kiyi_kapi_orulu", "kiyi_gecit", "kiyi_kanat", "kiyi_rihtim60_a", "kiyi_rihtim60_b", "kiyi_rihtim60_c", "kiyi_rihtim60_d", "kiyi_baba_a", "kiyi_baba_b",
	"kiyi_halka", "kiyi_fener_basi", "kiyi_basamak20", "kiyi_midye60", "kiyi_camur60", "kiyi_gomulu60"]
const EN := 3.1
const BOY := 3.0

var dizim: Array = []            # [[kayıt, Transform3D]] (SemtKur.diz biçimi)
var r := RandomNumberGenerator.new()
var _kayit := {}                 # parça|ton → kayıt


func _init(tohum := 1) -> void:
	r.seed = tohum


func koy(parca: String, xf: Transform3D, ton := -1.0) -> void:
	var t := snappedf(r.randf_range(0.34, 0.66) if ton < 0.0 else ton, 0.04)
	var a := "%s|%.2f" % [parca, t]
	if not _kayit.has(a):
		_kayit[a] = {"id": "sur", "semt": SEMT, "parca": parca, "k": 0, "ton": t}
	dizim.append([_kayit[a], xf])


static func olcekli(xf: Transform3D, o: Vector3) -> Transform3D:
	return Transform3D(Basis(xf.basis.x * o.x, xf.basis.y * o.y, xf.basis.z * o.z), xf.origin)


static func yer(cer: Transform3D, x: float, y: float, z: float, don := 0.0) -> Transform3D:
	return cer * Transform3D(Basis(Vector3.UP, deg_to_rad(don)), Vector3(x, y, z))


func _tas(satir: int, dip: bool) -> String:
	if satir == 0 and dip:
		return "kiyi_dip31_" + ("a" if r.randf() < 0.5 else "b")
	return "kiyi_yuz31_" + ["a", "b", "c"][mini(2, int(r.randf() * 2.7))]


## Yüz: en × boy. o: dip (bool, varsayılan true) · bosluk [[x0, x1, y0, y1], …] (kapı; o aralığa modül konmaz, kalan parça ölçeklenir)
##   pencere (0–1: üst sırada kepenkli kemer olasılığı) · pencere_y
func yuz(cer: Transform3D, en: float, boy: float, o := {}) -> void:
	if en < 0.4 or boy < 0.3:
		return
	var nr := maxi(1, roundi(boy / BOY))
	var hr := boy / nr
	for j in nr:
		var y0 := j * hr
		var arl: Array = [[-en * 0.5, en * 0.5]]
		for b: Array in o.get("bosluk", []):
			if float(b[3]) <= y0 + 0.3 or float(b[2]) >= y0 + hr - 0.3:
				continue
			var yeni: Array = []
			for a: Array in arl:
				if float(b[1]) <= a[0] or float(b[0]) >= a[1]:
					yeni.append(a)
					continue
				if float(b[0]) - float(a[0]) > 0.35:
					yeni.append([a[0], b[0]])
				if float(a[1]) - float(b[1]) > 0.35:
					yeni.append([b[1], a[1]])
			arl = yeni
		for a: Array in arl:
			var w := float(a[1]) - float(a[0])
			var n := maxi(1, roundi(w / EN))
			for i in n:
				var p := _tas(j, o.get("dip", true))
				if float(o.get("pencere", 0.0)) > 0.0 and j == int(o.get("pencere_y", nr - 1)) and r.randf() < float(o["pencere"]):
					p = "kiyi_yuz31_m"
				koy(p, olcekli(yer(cer, float(a[0]) + (i + 0.5) * w / n, y0, 0.0), Vector3(w / n / EN, hr / BOY, 1.0)))


## Köşe zinciri: iki yüzün birleştiği düşey ayrıt (don: 0 = +x +z köşesi, 90 = +x −z, 180 = −x −z, 270 = −x +z)
func kose(cer: Transform3D, x: float, z: float, don: float, boy: float) -> void:
	var nr := maxi(1, roundi(boy / BOY))
	for j in nr:
		koy("kiyi_kose30_a" if j == 0 else "kiyi_kose30_b", olcekli(yer(cer, x, j * boy / nr, z, don), Vector3(1.0, boy / nr / BOY, 1.0)))


## Diş sırası (korkuluk + diş), dış yüz boyunca; oy < 1: alçak korkuluk
func dis(cer: Transform3D, en: float, y: float, oy := 1.0) -> void:
	var n := maxi(1, roundi(en / 1.55))
	for i in n:
		var p: String = ["a", "b", "a", "b", "c"][int(r.randf() * 4.35)]
		koy("kiyi_dis15_" + p, olcekli(yer(cer, -en * 0.5 + (i + 0.5) * en / n, y, 0.0), Vector3(en / n / 1.55, oy, 1.0)))


func silme(cer: Transform3D, en: float, y: float) -> void:
	var n := maxi(1, roundi(en / 3.1))
	for i in n:
		koy("kiyi_silme31", olcekli(yer(cer, -en * 0.5 + (i + 0.5) * en / n, y, 0.0), Vector3(en / n / 3.1, 1.0, 1.0)))


func etek(cer: Transform3D, en: float, y: float, derin := 1.2) -> void:
	var n := maxi(1, roundi(en / 3.1))
	for i in n:
		koy("kiyi_etek31", olcekli(yer(cer, -en * 0.5 + (i + 0.5) * en / n, y, 0.0), Vector3(en / n / 3.1, 1.0, derin)))


## Üst döşeme: yüzden içeri (−z) `derin` m
func ust(cer: Transform3D, en: float, y: float, derin: float) -> void:
	var n := maxi(1, roundi(en / 3.1))
	var m := maxi(1, roundi(derin / 3.1))
	for i in n:
		for j in m:
			koy("kiyi_ust31", olcekli(yer(cer, -en * 0.5 + (i + 0.5) * en / n, y, -derin * j / m), Vector3(en / n / 3.1, 1.0, derin / m / 3.1)))


## Dikdörtgen kule: cer = plan ortası, dip; W (x) × D (z), boy H. yuzler: hangi yüzler ("onarkasagsol" içinden)
func kule(cer: Transform3D, W: float, D: float, H: float, o := {}) -> void:
	var f := {"on": [yer(cer, 0, 0, D * 0.5), W], "arka": [yer(cer, 0, 0, -D * 0.5, 180.0), W], "sag": [yer(cer, W * 0.5, 0, 0, 90.0), D], "sol": [yer(cer, -W * 0.5, 0, 0, 270.0), D]}
	for ad: String in f:
		if ad in o.get("yok", []):
			continue
		var c: Transform3D = f[ad][0]
		var en: float = f[ad][1]
		yuz(c, en - 0.8, H, {"dip": o.get("dip", true), "bosluk": o.get("bosluk", {}).get(ad, []), "pencere": 0.4 if ad == "on" else 0.0})
		dis(c, en - 0.6, H, 1.0 if ad != "arka" else 0.62)
		silme(c, en, float(o.get("silme", H - 2.4)))
	kose(cer, W * 0.5, D * 0.5, 0.0, H)
	kose(cer, W * 0.5, -D * 0.5, 90.0, H)
	kose(cer, -W * 0.5, -D * 0.5, 180.0, H)
	kose(cer, -W * 0.5, D * 0.5, 270.0, H)
	ust(f["on"][0], W, H, D)
