extends RefCounted
## KOLLUK UZANTISI: kol modelinin kolluğu bilekten 62 cm sonra bitiyor; el yukarı ya da ileri uzanınca kesik ucu kadraja giriyordu
## (kuleye tırmanan sol el, 30o). Uzantı, kolun kendi ağının omuz ucundan aynalanmış eşidir: ek yeri dikişsizdir, kol omza dek sürer.
## Kolluk düz bir çizgi olduğundan kadrajdan çıkan uzantı geri giremez: hiçbir duruşta fazladan bir şey görünmez.
## Kurulum:  KollukUzat.tak(rig)                       # kol modeli her kurulduğunda (Player yapar); ikinci çağrı bir şey yapmaz
##           KollukUzat.goster(rig, bilek_omuz)        # her kare: bileğin omza uzaklığı (m); kısa duruşta çizilmez
## Ayar: GOSTER (m): bu uzaklıktan sonra uzantı çizilir.

const AD := "KollukUzanti"
const GOSTER := 0.52


static func tak(rig: HandRig) -> void:
	if rig == null or not rig.model_mi() or rig._iskelet == null or rig._iskelet.get_node_or_null(AD) != null:
		return
	var isk := rig._iskelet
	var kol := isk.find_bone("Kol")
	if kol < 0:
		return
	var bag := BoneAttachment3D.new()
	bag.name = AD
	var ters := isk.get_bone_global_rest(kol).affine_inverse()
	for q: MeshInstance3D in isk.find_children("*", "MeshInstance3D", true, false):
		if not q.has_meta("kol_model") or q.mesh == null:      # yalnız kolun ve yenin ağı (manşet bilekte kalır)
			continue
		var u := MeshInstance3D.new()
		u.mesh = q.mesh
		u.transform = ters * Transform3D(Basis.from_scale(Vector3(1, 1, -1)), Vector3(0, 0, q.mesh.get_aabb().end.z * 2.0))
		for i in q.mesh.get_surface_count():
			u.set_surface_override_material(i, q.get_active_material(i))
		u.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		u.set_meta("birlik_yok", true)
		bag.add_child(u)
	isk.add_child(bag)
	bag.bone_name = "Kol"
	bag.visible = false


static func goster(rig: HandRig, bilek_omuz: float) -> void:
	if rig == null or rig._iskelet == null:
		return
	var n := rig._iskelet.get_node_or_null(AD) as Node3D
	if n:
		n.visible = bilek_omuz > GOSTER
