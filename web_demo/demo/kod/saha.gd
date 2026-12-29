class_name Saha
extends Node3D
## SAHA: demonun geçtiği yer. Görüntü pişmiş setten gelir (res://pismis, okuyucusu set_oku.gd: ışık, gök, parçalar, gedik aşamaları);
## ölçüler tanımdan ("saha"), zeminin yüksekliği setin ızgarasından. Oynanış yalnız buradaki sayılara bakar, görüntüye değil.

const Set := preload("res://pismis/set_oku.gd")

var t: Dictionary              # tanım["saha"]
var set_: Set
var ova_y := 0.0
var top_yeri := Vector3.ZERO
var hedef := Vector3.ZERO
var sur := {}
var asama := 0                 # gediğin aşaması (zemindeki moloz yığını buna bakar)
var gunes: DirectionalLight3D
var hal_ := "gunduz"
var golge_menzil := 22.0


func kur(tanim: Dictionary) -> void:
	t = tanim["saha"]
	ova_y = t["ova_y"]
	top_yeri = Tanim.v3(t["top"])
	hedef = Tanim.v3(t["hedef"])
	sur = t["sur"]
	golge_menzil = t["golge"][0]
	set_ = Set.new(self, t["hal"])
	set_.golge_menzil = golge_menzil
	set_.golge_dilim = int(t["golge"][1])
	hal(t["hal"])
	gunes = set_.gunes
	if (t["golge"] as Array).size() > 2:      # yakın dilimin payı: büyüdükçe elin altındaki gölge kenarı incelir (haritanın yarısı ona ayrılır)
		gunes.directional_shadow_split_1 = t["golge"][2]


## Günün hâli: "gunduz" ya da "gece". Gecenin parçaları (gece, halka_gece) baştan kurulur, yalnız görünürlük değişir: geçişte yükleme yok
func hal(ad: String) -> void:
	hal_ = ad
	set_.lamba_dugum = false
	set_.hal(ad)
	for p: String in set_.parca:
		if p in ["gece", "halka_gece"]:
			set_.parca[p].visible = ad == "gece"
		elif p == "halka":
			set_.parca[p].visible = ad != "gece"
	NoktaIsik.temizle()


## Parçayı gizler ya da gösterir (koşuda arkada kalan ordugâh ve batarya boşuna çizilmesin)
func goster(ad: String, acik: bool) -> void:
	if set_.parca.has(ad):
		set_.parca[ad].visible = acik


func parca(ad: String) -> void:
	set_.koy([ad])
	if ad in ["gece", "halka_gece"]:
		set_.parca[ad].visible = hal_ == "gece"


## Patlama anı: ortam ışığı x kadar ısınıp açılır (0: olağan)
func parla(x: float) -> void:
	set_.parla(x)


## Topun yerelindeki nokta (tanım "noktalar") → dünya, zemine oturmuş
func nokta(ad: String) -> Vector3:
	if ad == "hedef":
		return hedef
	if ad == "top":
		return top_yeri
	return yer(Tanim.v3(t["noktalar"][ad]))


func yer(p: Vector3) -> Vector3:
	var d := top_yeri + p
	d.y = zemin_y(d.x, d.z) + p.y
	return d


func zemin_y(x: float, z: float) -> float:
	var y: float = set_.yukselti(x, z, asama)
	if not is_nan(y):
		return y
	var h: Array = sur["hendek_z"]
	if z > float(h[1]):
		return ova_y
	if z > float(h[0]):
		return float(sur["hendek_dip"])
	return ova_y if z > float(sur["dis_z"][1]) else 0.0


## Gülle yolunda ilk çarpılan yer. Dönüş: {} ya da {"yer", "tur": yer | hendek | sur | ic}. kalan(x): gediğin o sütununda duran yükseklik
func carp(a: Vector3, b: Vector3, kalan: Callable) -> Dictionary:
	for s: Array in [["sur", float(sur["dis_z"][1]), float(sur["dis_h"]) + 1.0], ["ic", float(sur["ic_z"][1]), float(sur["ic_h"]) + 1.0]]:
		if a.z >= s[1] and b.z < s[1]:
			var p := a.lerp(b, (a.z - s[1]) / maxf(0.0001, a.z - b.z))
			var ust: float = minf(s[2], kalan.call(p.x)) if s[0] == "sur" else s[2]
			if p.y < ust:
				return {"yer": p, "tur": s[0]}
	var y := zemin_y(b.x, b.z)
	if b.y <= y:
		var k := clampf((a.y - y) / maxf(0.0001, a.y - b.y), 0.0, 1.0)
		var q := a.lerp(b, k)
		return {"yer": Vector3(q.x, y, q.z), "tur": "hendek" if q.z < float(sur["hendek_z"][1]) and q.z > float(sur["hendek_z"][0]) else "yer"}
	return {}
