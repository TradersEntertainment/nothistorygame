extends RefCounted
## Öküz sürücüsünün üvendiresi: sağ elde uzun değnek, ucunda küçük demir mıh.
## Kurmak: load("res://scripts/npc/uvendire.gd").kur(kisi) — kisi: iskeleti olan Soldier/Person. Dönen: değnek (iskelet yoksa null).
## Ayar: "boy" değneğin boyu (m)

const BOY := 1.9
const TUTUS := Vector3(0, -0.28, 0.06)      # dirsekten avuca
const DIP := 0.4                            # avucun altında kalan ucu
const AGAC := Color("6a4a2c")
const MIH := Color("4a4d52")


static func kur(kisi: Node3D, ayar := {}) -> Node3D:
	var rig = kisi.get("rig")
	var el: Node3D = rig.elbow_r if rig else null
	if el == null:
		return null
	var boy: float = ayar.get("boy", BOY)
	var g := Node3D.new()
	g.name = "Uvendire"
	el.add_child(g)
	g.position = TUTUS
	Props.cyl(g, 0.02, boy, Vector3(0, boy * 0.5 - DIP, 0), AGAC, Vector3.ZERO, 5)
	Props.cyl(g, 0.012, 0.08, Vector3(0, boy - DIP + 0.03, 0), MIH, Vector3.ZERO, 4)
	if EsyaModel.k38_el(g, "uvendire") != null:
		g.set_meta("esya_tur", "rod")
	return g
