extends Node3D
## kase_tutus.gd içiş ölçümü (görünmeden): kenar-dudak uzaklığı, parmak uçları ve kenarın göze göre yüksekliği
const KASE := preload("res://scripts/npc/kase_tutus.gd")
const DENE := [
	{"ic_parmak": Vector3(0, 1, 0.1)}, {}, {"egim": 14.0}, {"egim": 14.0, "ic_alt": 0.45}, {"egim": 14.0, "ic_alt": 0.3},
	{"egim": 14.0, "ic_alt": 0.8}, {"egim": 14.0, "ic_parmak": Vector3(0, -0.4, 1)}, {"egim": 14.0, "ic_parmak": Vector3(-0.6, -0.2, 1), "ic_dirsek": Vector3(1.0, -0.4, 0.0)},
]
var g: Node


func _kemik(ad: String) -> Vector3:
	var i: int = g.skel.find_bone(ad)
	return (g.skel.global_transform * g.skel.get_bone_global_pose(i)).origin if i >= 0 else Vector3.INF


func _ready() -> void:
	Props.solid(self, Vector3(20, 1.0, 20), Vector3(0, -0.5, 0), Color.WHITE)
	var c := Camera3D.new()
	add_child(c)
	c.position = Vector3(0, 1.6, 1.6)
	c.current = true
	var p := Person.new({"coat": Color("2f4a2a"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true})
	add_child(p)
	for i in 400:
		await get_tree().process_frame
		g = p.get_node_or_null("GDeri")
		if g and g.get("skel"):
			break
	await get_tree().create_timer(0.6).timeout
	for n in DENE.size():
		var kap := Node3D.new()
		Props.cyl(kap, 0.08, 0.07, Vector3.ZERO, Color("e8e0d0"), Vector3.ZERO, 10)
		EsyaModel.k38_el(kap, "corba_kasesi")
		var k = KASE.kur(p, kap, DENE[n])
		k.ic()
		await get_tree().create_timer(1.35).timeout
		var ag: Vector3 = p.to_global(k._agiz[0])
		var bb: Basis = kap.global_basis.orthonormalized()
		var m: Vector3 = kap.global_transform * (k._orta / k._olcek)
		var s := ""
		for e in ["L", "R"]:
			var ust := -9.0
			for f in ["Index4", "Middle4", "Ring4", "Pinky4", "Thumb4", "Index2", "Middle2", "Pinky2", "Hand"]:
				ust = maxf(ust, _kemik("%s_%s" % [e, f]).y)
			s += " %s: en_ust-agiz=%.3f orta_uc=%s isaret_kok=%s basp=%s bilek=%s dirsek=%s" % [e, ust - ag.y, (_kemik(e + "_Middle4") - m).snappedf(0.01), (_kemik(e + "_Index1") - m).snappedf(0.01),
				(_kemik(e + "_Thumb4") - m).snappedf(0.01), (_kemik(e + "_Hand") - m).snappedf(0.01), (_kemik(e + "_Forearm") - m).snappedf(0.01)]
		var uzak: Vector3 = m + bb.z * k._r + bb.y * k._boy * 0.5
		print("TD %d ic=%.2f merkez-agiz=%s uzak_kenar-agiz=%.3f%s" % [n, k._ic, (m - ag).snappedf(0.001), uzak.y - ag.y, s])
		KASE.birak(p)
		await get_tree().create_timer(0.5).timeout
	print("TD BITTI")
	OS.kill(OS.get_process_id())
