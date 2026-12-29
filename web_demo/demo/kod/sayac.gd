class_name Sayac
extends Node
## SAYAÇ: oyuncunun kendi sayıları (atış, isabet, süre, yürünen yol) ve bitiş tutanağının verisi. Kartı kabuk çizer; ne yazacağı tanımdadır
## (bitis.tutanak): satırda "bicim" varsa metindeki {atis} {isabet} {oran} {ton} {dk} {sn} {yol} dolar, "deger" varsa kaydın karşılığı yazılır.
## Atış yalnız oyuncunun ateşlediği adımlarda (ATIS_TURU) sayılır: karşı topun, gece topunun ve geri sarmanın güllesi onun değildir.
## Kaynağı hiç dolmamış satır yazılmaz: kart olmayan bir şeyi söylemez. Adımlar d.durum["..."] ile yeni sayı ekleyebilir, {ad} olarak kullanılır.

const ATIS_TURU: Array[String] = ["top_atis"]

var d: Demo
var sure := 0.0
var yol := 0.0
var atis := 0
var _yer := Vector3.INF
var _havada := false
var _basladi := false


func kur(p: Demo) -> void:
	d = p
	d.akis.adim_basladi.connect(func(_ad: String) -> void: _basladi = true)


func _process(dt: float) -> void:
	if not _basladi:
		return
	sure += dt / maxf(Engine.time_scale, 0.05)
	var h := d.top.gulle.visible      # uçan gülle: her görünüşü bir atış
	if h and not _havada and d.akis.ayar.get("tur", "") in ATIS_TURU:
		atis += 1
	_havada = h
	if _yer != Vector3.INF and d.oyuncu.hiz > 0.1:
		yol += minf(_yer.distance_to(d.oyuncu.yer), 1.0)
	_yer = d.oyuncu.yer


func dur() -> void:
	_basladi = false


func sayilar(t: Dictionary) -> Dictionary:
	var s := d.durum.duplicate()
	var n := int(s.get("atis", atis))
	var i := int(s.get("isabet", 0))
	n = maxi(n, i)
	var ton := "%.1f" % (n * float(t.get("gulle_kg", 0.0)) / 1000.0)
	s.merge({"atis": n, "isabet": i, "oran": int(round(100.0 * i / maxf(1.0, n))), "ton": ton.replace(".", ",") if Tanim.dil == "tr" else ton,
		"dk": int(sure) / 60, "sn": "%02d" % (int(sure) % 60), "yol": int(yol)}, true)
	return s


func tutanak(t: Dictionary) -> Dictionary:
	var s := sayilar(t)
	var satir: Array = []
	for r: Dictionary in t["satirlar"]:
		if r.has("bicim"):
			satir.append([Tanim.s(r["etiket"]), Tanim.s(r["bicim"]).format(s)])
			continue
		var v: Variant = s.get(r["kaynak"], "")
		var y: String = Tanim.s(r["deger"][v]) if r.has("deger") and r["deger"].has(v) else "" if r.has("deger") else str(v)
		if y != "":
			satir.append([Tanim.s(r["etiket"]), y])
	var unvan := ""
	for u: Array in t.get("unvan", []):      # [en az isabet oranı, metin], büyükten küçüğe
		if unvan == "" and float(s["oran"]) >= float(u[0]) * 100.0:
			unvan = Tanim.s(u[1])
	print("OLC TUTANAK ", s)
	return {"satirlar": satir, "ipucu": _bak(t.get("ipucu", {}), s), "damga": _bak(t.get("damga", {}), s), "unvan": unvan, "no": "1453/0507-%04d" % (int(sure * 100.0) % 10000),
		"dugmeler": t["dugmeler"], "indir": t.get("indir_adres", ""), "indir_not": (t.get("indir_not", {}) as Dictionary).get(Tanim.dil, "")}


## {"kaynak": "care", "bant": "D_..."}: kaydın değerine göre metin
func _bak(k: Dictionary, s: Dictionary) -> String:
	var v: Variant = s.get(k.get("kaynak", ""), "")
	return Tanim.s(k[v]) if k.has(v) and str(v) != "" else ""
