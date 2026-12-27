extends RefCounted
## Havada duran söz (Label3D): konuşanla oyuncu arasında duvar yoksa araya giren eşya (küre, vitrin, masa süsü) yazıyı örtmez; duvar varsa örter.
## Kurulum: her karede HavaYazisi.okunur(yazi, kamera, konusanin_basi). Yazıyı gizleyip açmak çağıranın işidir, burada yalnız örtme kararı verilir.
## Ayar: DUVAR = ışının çarptığı katman (duvar, sütun, zemin), ONCE = yazının öbür saydam yüzeylerden (cam, duman) sonra çizilme sırası.

const DUVAR := 1
const ONCE := 20


static func okunur(yazi: Label3D, kamera: Camera3D, bas: Vector3) -> void:
	if yazi == null or kamera == null or not yazi.is_inside_tree():
		return
	var acik := _acik(kamera, yazi.global_position) or _acik(kamera, bas)
	if yazi.no_depth_test == acik:
		return
	yazi.no_depth_test = acik
	yazi.render_priority = ONCE if acik else 0
	yazi.outline_render_priority = yazi.render_priority - 1


static func _acik(kamera: Camera3D, nokta: Vector3) -> bool:
	var s := PhysicsRayQueryParameters3D.create(kamera.global_position, nokta, DUVAR)
	var o := kamera.get_parent() as CollisionObject3D      # kamera oyuncudaysa kendi gövdesi engel sayılmaz
	if o != null:
		s.exclude = [o.get_rid()]
	return kamera.get_world_3d().direct_space_state.intersect_ray(s).is_empty()
