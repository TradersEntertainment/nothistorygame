extends RefCounted
## HENDEK MERDİVENİ: hendeğin iç yüzüne dayalı hücum merdivenleri; düşen ya da inen W ile tırmanıp çıkar.
## Kurulur: `var dipler := HendekMerdiveni.kur(self, sur, [-16.0, 16.0], "ova")`. Döner: her merdivenin dibi (dünya), verilen sırayla.
## Ayarlar: sur = hendek_dip_y, hendek_z0/z1, ova_y ve teras_y veren set · xler = x yerleri (dünya) · yaka = çıkılan yan: "ova" | "sur"

const EGIM := 15.0             # duvara yatıklık (derece)
const TASAR := 0.7             # başı yakanın üstünde bu kadar kalır (tutunacak yer)
const PAY := 0.12
const ARA := 0.1               # tepesiyle duvar arası
const AGAC := Color("6a4a2c")


static func kur(host: Node3D, sur, xler: Array, yaka: String) -> Array:
	var dip: float = sur.hendek_dip_y()
	var ova := yaka == "ova"
	var ust: float = sur.ova_y() if ova else sur.teras_y()
	var boy := (ust + PAY - dip) / cos(deg_to_rad(EGIM)) + TASAR
	var kay := (boy - TASAR) * sin(deg_to_rad(EGIM)) + ARA
	var dipler: Array = []
	for x: float in xler:
		var m := Ladder.new(boy, EGIM, AGAC)
		m.position = Vector3(x, dip, sur.hendek_z1() - kay if ova else sur.hendek_z0() + kay)
		if ova:
			m.rotation.y = PI
		host.add_child(m)
		dipler.append(m.position)
	return dipler
