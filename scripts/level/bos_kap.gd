extends RefCounted
## BOŞ KAP: suyu ya da çorbası modele yapışık kova, kazan, tas boşalınca ağzından içi görünsün (su hâlâ dolu görünüyordu).
## Kurulum:  BosKap.kur(kap, yari_cap, agiz_y)      # kabın yerelinde: içteki sıvının yarıçapı ve yüksekliği. Döner: örtü düğümü
## Ayarlar:  kur'un ahsap (yan duvar) ve dip renkleri; doldurmak için dönen düğümü sil

static func kur(kap: Node3D, yari_cap: float, agiz_y: float, ahsap := Color("6b4c30"), dip := Color("140c07")) -> MeshInstance3D:
	# Dip karanlık, kenara doğru iç duvar açılır: düz koyu daire kapak gibi duruyordu
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.58, 0.8, 0.975, 0.985])
	g.colors = PackedColorArray([dip, dip.lerp(ahsap, 0.08), dip.lerp(ahsap, 0.5), ahsap, Color(ahsap, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.roughness = 0.95
	var p := PlaneMesh.new()
	p.size = Vector2.ONE * yari_cap * 2.0
	p.material = m
	var o := MeshInstance3D.new()
	o.name = "BosKap"
	o.mesh = p
	o.position.y = agiz_y
	kap.add_child(o)
	return o
