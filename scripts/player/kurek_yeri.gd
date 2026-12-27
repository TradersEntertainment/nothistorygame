extends RefCounted
## KÜREK YERİ: tek büyük küreği iki elle çeken oyuncunun küreği hep önünde durur, bakışı ufku ve elindeki sapı birlikte gören açıya iner.
## Kurulum: const KurekYeri := preload("res://scripts/player/kurek_yeri.gd")   (kavrama: OarGrip.phantom'un döndürdüğü)
##   KurekYeri.cevir(kavrama, true)            oturuş pruvaya döner, sap itilir (false: kıça döner, çekilir); ekran kararıkken çağrılır
##   await KurekYeri.bak(player, kavrama, hedef)   baş küreğe döner; hedef yandaysa en çok YAN_EN kadar ona kayar, teknenin dönüşüne uyar
##   (dördüncü ayar süre, 0: hemen; beşinci bakışın inişi: karşıda ayakta biri varsa yüzü kadrajda kalsın diye azaltılır)
## Ayarlar: aşağıdaki dört sayı

const ARA := 0.5          # ıskarmozun koltuktan uzaklığı (m): sap oturanın önünden geçer
const DIKME := 0.16       # ıskarmoz dikmesinin boyu (m)
const EGIM := 0.24        # bakışın ufkun altına inişi (rad): eller karenin altında, ufuk üst üçte birde
const YAN_EN := 0.32      # bakışın küreğin yönünden en çok sapması (rad)


static func cevir(g: OarGrip, pruva: bool) -> void:
	var tekne := g.frame.get_parent() as Node3D
	var z := g.frame.position.z + (-ARA if pruva else ARA)
	for e: Dictionary in g.oars:
		var o: Node3D = e["node"]
		var dikili: Array = o.get_meta("dikmeler", [o.position.z])
		o.position.z = z
		if dikili.all(func(q: float) -> bool: return absf(q - z) > 0.05):      # her ıskarmozun kendi iki dikmesi var
			dikili.append(z)
			for dz: float in [-0.075, 0.075]:
				Props.cyl(tekne, 0.022, DIKME + 0.1, o.position + Vector3(0, -DIKME * 0.5 + 0.05, dz), Color("4a3422"), Vector3.ZERO, 4)
		o.set_meta("dikmeler", dikili)
	g.frame.rotation.y = PI if pruva else 0.0
	g.push = pruva
	g._boat = null      # OarGrip koltuğu yeniden okur


static func bak(oyuncu: Player, g: OarGrip, hedef: Vector3, sn := 0.9, egim := EGIM) -> void:
	var tekne := g.frame.get_parent() as Node3D
	var on := g.frame.rotation.y + PI      # küreğe bakan yön, teknenin yerelinde (oyuncu -Z'sine bakar)
	var to := hedef - oyuncu.global_position
	var yan := wrapf(atan2(-to.x, -to.z) - tekne.global_rotation.y - on, -PI, PI)
	var r1 := on + clampf(yan, -YAN_EN, YAN_EN)
	if Stage.fast() or sn <= 0.0:
		oyuncu.rotation.y = tekne.global_rotation.y + r1
		oyuncu.camera.rotation.x = -egim
		return
	var r0 := oyuncu.rotation.y - tekne.global_rotation.y
	var x0 := oyuncu.camera.rotation.x
	var tw := oyuncu.create_tween()
	tw.tween_method(func(u: float) -> void:
		if is_instance_valid(tekne):
			oyuncu.rotation.y = tekne.global_rotation.y + lerp_angle(r0, r1, u)
			oyuncu.camera.rotation.x = lerpf(x0, -egim, u), 0.0, 1.0, sn).set_trans(Tween.TRANS_SINE)
	await tw.finished
