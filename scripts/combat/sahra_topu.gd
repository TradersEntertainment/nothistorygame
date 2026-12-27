extends Node3D
## SAHRA TOPU: iki büyük tekerli, kuyruklu, ayrı namlulu top (1815 on iki librelik; aynı düğüm adlarıyla kurulan her model olur).
##   const SahraTopu := preload("res://scripts/combat/sahra_topu.gd")
##   var top := SahraTopu.kur(host, Vector3(0, 0, 0), 0.0)      # namlu düğümün −Z'sine bakar, tekerler yere basar
## Çocuklar: "Pivot" (muylu; yükseklik açısı bunun rotation.x'i), "Pivot/Muzzle" (ağız), "Pivot/Falya" (fitil deliği), "TekerSol", "TekerSag". CannonCrew'a olduğu gibi verilir.
##   top.yuvarla(m): kendi ekseninde m ilerlemiş gibi tekerleri döndürür   ·   top.jant(yan, açı): teker çemberinde tutulacak nokta (yerel)

const MODEL := "esya_fr_top_12lik"
var teker_r := 0.765
var teker_x := 0.765
var _teker: Array[Node3D] = []


static func kur(ebeveyn: Node3D, yer: Vector3, yaw_deg := 0.0, ayar := {}) -> Node3D:
	var g: Node3D = (load("res://scripts/combat/sahra_topu.gd") as GDScript).new()
	g.name = "SahraTopu"
	g.position = yer
	g.rotation.y = deg_to_rad(yaw_deg)
	ebeveyn.add_child(g)
	g._yap(String(ayar.get("model", MODEL)), float(ayar.get("aci", 0.0)), bool(ayar.get("carpisma", true)))
	return g


static func var_mi(model := MODEL) -> bool:
	return EsyaModel.var_mi(model)


func _yap(model: String, aci: float, carpisma: bool) -> void:
	var kok := EsyaModel.ornek(model)
	kok.rotation.y = PI            # modelin namlusu +Z'ye bakar
	add_child(kok)
	EsyaModel._malzeme(kok, model, {})
	var ters := global_transform.affine_inverse()
	for ad: String in ["TekerSol", "TekerSag"]:
		var t := kok.find_child(ad, true, false) as Node3D
		if t:
			_teker.append(t)
			var o := (ters * t.global_transform).origin
			teker_r = o.y
			teker_x = absf(o.x)
	var n := kok.find_child("Namlu", true, false) as Node3D
	var pv := Node3D.new()
	pv.name = "Pivot"
	add_child(pv)
	if n == null:      # model açılamadı: namlusuz da kurulur
		n = Node3D.new()
		kok.add_child(n)
	pv.position = (ters * n.global_transform).origin
	n.reparent(pv)
	var mz := Node3D.new()
	mz.name = "Muzzle"
	pv.add_child(mz)
	var k := ((ters * n.global_transform) * (n as MeshInstance3D).get_aabb()) if n is MeshInstance3D else AABB(Vector3(-0.2, 0.9, -1.2), Vector3(0.4, 0.4, 2.2))
	mz.position = Vector3(0, 0, k.position.z - pv.position.z)
	var fl := Node3D.new()
	fl.name = "Falya"
	pv.add_child(fl)
	fl.position = Vector3(0, 0.165, k.end.z - pv.position.z - 0.26)      # kuyruk topuzunun önünde, üstte
	pv.rotation.x = deg_to_rad(aci)
	if carpisma:
		var b := StaticBody3D.new()
		b.name = "Govde3B"
		add_child(b)
		for q: Array in [[Vector3(1.9, 1.45, 1.5), Vector3(0, 0.75, 0)], [Vector3(0.5, 0.9, 1.7), Vector3(0, 0.5, 1.5)], [Vector3(0.45, 0.45, 0.7), Vector3(0, 1.05, -0.95)]]:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = q[0]
			cs.shape = bs
			cs.position = q[1]
			b.add_child(cs)


func yuvarla(m: float) -> void:
	for t in _teker:
		t.rotation.x += m / teker_r            # model +Z'ye bakar, düğüm −Z'ye: ileri gidiş +x dönüşü


## Teker çemberinde nokta (düğümün yereli). yan: −1 sol, +1 sağ; aci derece: 0 arkada göbek hizası, 90 tepe
func jant(yan: float, aci: float) -> Vector3:
	var r := teker_r - 0.03
	return Vector3(yan * (teker_x + 0.02), teker_r + r * sin(deg_to_rad(aci)), r * cos(deg_to_rad(aci)))
