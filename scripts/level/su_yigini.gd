extends RefCounted
## SuYigini: suya düşen yıkıntının dipten su yüzüne yükselen yığını (parçalar su yüzünde kalas gibi asılı durmaz).
## Kurulum: SuYigini.dok(parent, a, b, ag, malzeme, {ayar}) -> MultiMeshInstance3D   (a–b: sırtın iki ucu, y'si sırtın yüksekliği)
## Ayarlar: dip (tabanın y'si), en_dip ve en_ust (yarı genişlik, m), kat (düşey aralık), ara (boyuna aralık), boy (parça ölçeği
##   aralığı), renk, koyu (en çok koyulaşma), tohum, sn (0'dan büyükse bu kadar sonra görünür: parça düşerken)

const AYAR := {"dip": 0.0, "en_dip": 1.15, "en_ust": 0.3, "kat": 0.42, "ara": 0.62, "boy": Vector2(1.0, 1.5), "renk": Color.WHITE,
	"koyu": 0.3, "tohum": 7, "sn": 0.0}


static func dok(parent: Node3D, a: Vector3, b: Vector3, ag: Mesh, malzeme: Material, ayar := {}) -> MultiMeshInstance3D:
	var s := AYAR.merged(ayar, true)
	var r := RandomNumberGenerator.new()
	r.seed = int(s["tohum"])
	var boyuna := b - a
	boyuna.y = 0.0
	var len := boyuna.length()
	var ileri := boyuna / maxf(len, 0.01)
	var yan := Vector3(-ileri.z, 0, ileri.x)
	var dip := float(s["dip"])
	var ust := maxf((a.y + b.y) * 0.5, dip + 0.1)
	var bb: Vector2 = s["boy"]
	var xf: Array = []
	var rk: Array = []
	var y := dip + 0.1
	while y < ust:
		var k := (y - dip) / (ust - dip)
		var en := lerpf(float(s["en_dip"]), float(s["en_ust"]), k)
		var uc := (1.0 - k) * float(s["en_dip"]) * 0.8      # yığın uçlara da yayılır
		var t := -uc
		while t <= len + uc:
			for sx: float in ([-1.0, 1.0] if en > 0.35 else [0.0]):
				var yer := a + ileri * (t + r.randf_range(-0.18, 0.18)) + yan * (sx * en * r.randf_range(0.45, 1.0))
				yer.y = y + r.randf_range(-0.12, 0.12)
				var don := Basis.from_euler(Vector3(r.randf_range(-0.5, 0.5), r.randf() * TAU, r.randf_range(-0.5, 0.5)))
				xf.append(Transform3D(don.scaled(Vector3.ONE * r.randf_range(bb.x, bb.y)), yer))
				rk.append((s["renk"] as Color).darkened(r.randf() * float(s["koyu"])))
			t += float(s["ara"])
		y += float(s["kat"])
	var m: MultiMeshInstance3D = Scenery.scatter(parent, ag, xf, rk, malzeme)
	m.name = "SuYigini"
	if float(s["sn"]) > 0.0:
		m.visible = false
		parent.get_tree().create_timer(float(s["sn"]), false).timeout.connect(func() -> void:
			if is_instance_valid(m):
				m.visible = true)
	return m
