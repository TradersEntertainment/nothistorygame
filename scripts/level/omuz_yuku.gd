extends RefCounted
## Kişinin omzunda uzun yük (direk, kiriş, seren): Person.carry("plank")'ın omuz yeri ve eli, istenen modelle; ince kalas değil.
## Kur: `OmuzYuku.ver(kisi, "direk")`, yerine varınca `OmuzYuku.al(kisi)` (yük dünyada kalır, döner; çağıran siler ya da yerine koyar).
## Ayar: ad (esya/el/esya_<ad> modeli, boyu Y ekseninde), yarı boy ve yarıçap (model yoksa çizilen kütük).

const Lagim := preload("res://scripts/level/lagim_model.gd")


static func ver(kisi: Node3D, ad := "direk", yari_boy := 1.0, yaricap := 0.08) -> void:
	if not kisi.has_method("carry"):
		return
	kisi.call("carry", "plank")
	var c := kisi.get("_carried") as Node3D
	if c == null:
		return
	for m in c.get_children():
		m.free()
	var a := Node3D.new()
	a.position.z = -0.15
	c.add_child(a)
	if EsyaModel.k38_el(a, ad, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)) == null:
		Lagim.kutuk(a, Vector3(0, 0, -yari_boy), Vector3(0, 0, yari_boy), yaricap)


static func al(kisi: Node3D) -> Node3D:
	return kisi.call("drop_carry") if kisi.has_method("drop_carry") else null
