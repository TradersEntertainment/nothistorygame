extends RefCounted
## SEKEN GÜLLE: demir gülle yere yatık inerse seker, dik inerse saplanır. Saf hesap: sahne, düğüm, fizik motoru istemez.
## Kurulum: const Sekme := preload("res://scripts/combat/sekme.gd")  ·  var y := Sekme.yol(agiz, hiz_vektoru, yuzey)  ·  Sekme.yer(y, t)
##   yuzey: (x, z) -> {"tur": "su", "y": 0.0}  ("tur" YUZEY tablosunun anahtarı; eksikse "toprak"). Nişan yayı da uçuş da AYNI yolu okur.
## Ayarlar (dördüncü değer): AYAR tablosu. Yeni zemin: YUZEY'e satır ekle ya da ayarda "yuzey_ek": {"buz": {...}} ver.

## aci: bundan yatık inerse seker (derece; 0 = hep saplanır) · dusey, yatay: sekince kalan hız payı · yuvarlan: sekemeyecek kadar
## yavaşlayınca yerde yürüdüğü yol (m, saniyedeki her 10 m için) · renk: nişan halkası
const YUZEY := {
	"su": {"aci": 9.0, "dusey": 0.62, "yatay": 0.88, "yuvarlan": 0.0, "renk": Color("58a8e8")},
	"cim": {"aci": 7.0, "dusey": 0.45, "yatay": 0.80, "yuvarlan": 1.6, "renk": Color("8cc44a")},
	"toprak": {"aci": 8.0, "dusey": 0.50, "yatay": 0.82, "yuvarlan": 2.4, "renk": Color("d8b070")},      # kuru, sıkı
	"camur": {"aci": 0.0, "dusey": 0.0, "yatay": 0.0, "yuvarlan": 0.0, "renk": Color("8a5a34")},
	"tas": {"aci": 24.0, "dusey": 0.40, "yatay": 0.70, "yuvarlan": 3.0, "renk": Color("c8c4bc")},
}
const AYAR := {
	"g": 9.8,
	"adim": 1.0 / 60.0,        # zemin araması bu aralıkla yapılır, değdiği an ikiye bölerek bulunur
	"sure": 14.0,              # en uzun uçuş (sn)
	"en_cok": 8,               # en çok sekme
	"en_az_dusey": 0.40,       # m/sn: bundan az zıplayan gülle artık sekmez, yuvarlanır
	"yuzey_ek": {},
}


## Güllenin bütün yolu. Dönüş:
##   parca: [{"t", "sure", "p", "v"}]                        peş peşe eğik atışlar
##   degis: [{"t", "p", "v", "tur", "aci", "sekti"}]          yere her değiş (sonuncusu saplandığı ya da durduğu yer)
##   sekme: sekme sayısı · son: durduğu yer · sure: toplam süre · yuvarlan: son değişten sonra yerde yürüdüğü yol (m)
static func yol(p0: Vector3, hiz: Vector3, yuzey: Callable, ayar := {}) -> Dictionary:
	var a := AYAR.merged(ayar, true)
	var tablo := YUZEY.merged(a["yuzey_ek"], true)
	var g: float = a["g"]
	var adim: float = a["adim"]
	var parca: Array = []
	var degis: Array = []
	var p := p0
	var v := hiz
	var t := 0.0
	var sekme := 0
	var yuvar := 0.0
	while t < float(a["sure"]):
		var s := _degis_ani(p, v, g, adim, float(a["sure"]) - t, yuzey)
		parca.append({"t": t, "sure": s, "p": p, "v": v})
		var q := at(p, v, s, g)
		var w := v + Vector3(0, -g * s, 0)
		t += s
		if t >= float(a["sure"]) - 0.0001:      # hiç inmedi
			p = q
			break
		var z: Dictionary = yuzey.call(q.x, q.z)
		var tur := String(z.get("tur", "toprak"))
		var k: Dictionary = tablo.get(tur, tablo["toprak"])
		var yatay := Vector2(w.x, w.z).length()
		var aci := rad_to_deg(atan2(-w.y, maxf(yatay, 0.001)))
		var yeni_dusey := -w.y * float(k["dusey"])
		var seker := float(k["aci"]) > 0.0 and aci <= float(k["aci"]) and sekme < int(a["en_cok"])
		if seker and yeni_dusey < float(a["en_az_dusey"]):
			seker = false
			yuvar = yatay * 0.1 * float(k["yuvarlan"])
		q.y = float(z.get("y", q.y))
		degis.append({"t": t, "p": q, "v": w, "tur": tur, "aci": aci, "sekti": seker})
		p = q
		if not seker:
			break
		sekme += 1
		v = Vector3(w.x * float(k["yatay"]), yeni_dusey, w.z * float(k["yatay"]))
	var son := p
	if yuvar > 0.0:
		var f := Vector3(v.x, 0, v.z).normalized()
		son = p + f * yuvar
		son.y = float((yuzey.call(son.x, son.z) as Dictionary).get("y", p.y))
	return {"parca": parca, "degis": degis, "sekme": sekme, "son": son, "sure": t, "yuvarlan": yuvar, "g": g}


## Eğik atışta s saniye sonraki yer
static func at(p: Vector3, v: Vector3, s: float, g := 9.8) -> Vector3:
	return p + v * s + Vector3(0, -0.5 * g * s * s, 0)


## Güllenin t anındaki yeri (0 .. sure)
static func yer(y: Dictionary, t: float) -> Vector3:
	var pr: Array = y["parca"]
	for i in range(pr.size() - 1, -1, -1):
		var k: Dictionary = pr[i]
		if t >= float(k["t"]) or i == 0:
			return at(k["p"], k["v"], clampf(t - float(k["t"]), 0.0, float(k["sure"])), float(y["g"]))
	return y["son"]


## Yolun a..b saniyesinden n nokta (nişan yayı); yalnız ilk değişe kadar istenirse b = degis[0]["t"]
static func noktalar(y: Dictionary, n: int, a := 0.0, b := -1.0) -> PackedVector3Array:
	var out := PackedVector3Array()
	var son := float(y["sure"]) if b < 0.0 else b
	for i in n:
		out.append(yer(y, lerpf(a, son, float(i) / maxi(n - 1, 1))))
	return out


## Nişan halkasının biçimi: yatık inen gülle uzun, dik inen yuvarlak iz bırakır (uzunun ene oranı, 1..4)
static func yassilik(aci: float) -> float:
	return clampf(0.30 / sin(deg_to_rad(clampf(aci, 0.5, 90.0))), 1.0, 4.0)


## İlk değişi `uzak` metreye düşüren yükseklik (derece); bulunamazsa en yakını. yon: yatay birim yön
static func yukseklik_bul(agiz: Vector3, yon: Vector3, hiz: float, uzak: float, yuzey: Callable, en_az := -2.0, en_cok := 12.0) -> float:
	var iyi := en_az
	var fark := INF
	var e := en_az
	while e <= en_cok:
		var y := yol(agiz, (yon * cos(deg_to_rad(e)) + Vector3.UP * sin(deg_to_rad(e))) * hiz, yuzey, {"en_cok": 0})
		if not (y["degis"] as Array).is_empty():
			var q: Vector3 = y["degis"][0]["p"]
			var d := absf(Vector2(q.x - agiz.x, q.z - agiz.z).length() - uzak)
			if d < fark:
				fark = d
				iyi = e
		e += 0.1
	return iyi


static func _degis_ani(p: Vector3, v: Vector3, g: float, adim: float, sinir: float, yuzey: Callable) -> float:
	var t0 := 0.0
	var t1 := 0.0
	while t1 < sinir:
		t1 = minf(t1 + adim, sinir)
		if v.y - g * t1 < 0.0 and _alt(at(p, v, t1, g), yuzey):
			for i in 14:
				var m := (t0 + t1) * 0.5
				if v.y - g * m < 0.0 and _alt(at(p, v, m, g), yuzey):
					t1 = m
				else:
					t0 = m
			return t1
		t0 = t1
	return sinir


static func _alt(q: Vector3, yuzey: Callable) -> bool:
	return q.y <= float((yuzey.call(q.x, q.z) as Dictionary).get("y", 0.0))
