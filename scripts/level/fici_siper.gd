extends RefCounted
## FIÇI SİPERİ: yolun bittiği yeri toprak dolu fıçılar ve üstlerindeki küfelerle kapatır; sınır gözle görülür, üstünden aşılmaz.
## Kur: preload("res://scripts/level/fici_siper.gd").kur(host, a, b, {"tohum": 3})   a–b: kapatılan hattın yerdeki iki ucu (yerel)
## Ayarlar: AYAR tablosu.

const Mutfak := preload("res://scripts/level/mutfak.gd")
const AYAR := {
	"en": 0.62,                  # bir fıçının hatta kapladığı yer (m); fıçılar hattı boşluksuz doldurur
	"boy": 0.95,                 # fıçının boyu (m)
	"kufe": Vector3(0.6, 0.5, 0.6),      # üstteki toprak dolu küfe; sıfır: küfe yok
	"kati": 1.6,                 # çarpışmanın boyu (m)
	"derin": 0.62,               # çarpışmanın kalınlığı (m)
	"tonlar": [Color(1, 1, 1), Color(0.86, 0.84, 0.8), Color(1.04, 0.9, 0.76)],
	"tohum": 1,
}


static func kur(host: Node3D, a: Vector3, b: Vector3, ayar_ := {}) -> Node3D:
	var ay := AYAR.merged(ayar_, true)
	var rn := RandomNumberGenerator.new()
	rn.seed = ay["tohum"]
	var kok := Node3D.new()
	kok.name = "FiciSiper"
	host.add_child(kok)
	var hat := b - a
	var uzun := maxf(0.4, Vector2(hat.x, hat.z).length())
	var adet := maxi(1, roundi(uzun / float(ay["en"])))
	var cap := uzun / adet      # hattı tam doldurur
	var boy: float = ay["boy"]
	var tonlar: Array = ay["tonlar"]
	var kufe: Vector3 = ay["kufe"]
	for i in adet:
		var p := a + hat * ((i + 0.5) / adet)
		Mutfak.esya(kok, "esya_fici", p, Vector3(cap, boy, cap), rn.randf() * 360.0, {"doygunluk": rn.randf_range(0.5, 0.9), "ton": tonlar[i % tonlar.size()]})
		if kufe != Vector3.ZERO:
			Mutfak.toprak_kufe(kok, p + Vector3(0, boy - 0.03, 0), kufe, rn.randf() * 360.0, Color("5a4630"), int(ay["tohum"]) + i)
	Mutfak.kati(kok, Vector3(uzun, ay["kati"], ay["derin"]), a + hat * 0.5 + Vector3(0, float(ay["kati"]) * 0.5, 0), -rad_to_deg(atan2(hat.z, hat.x)))
	return kok
