extends RefCounted
## BOŞ EL: oyuncunun elindeki çanta eşyası (ya da kumanda) cebe iner, avucu açılır; istenirse avucunda küçük bir nesne durur (pamuk, para, tohum).
## Kurulum: var birak := BosEl.al(player, nesne)   …el hareketi…   birak.call()      (birak ikinci kez çağrılırsa bir şey yapmaz)
## Bırakınca nesne silinir, eşya eski tutuşuyla geri çıkar. Neden: kulağa pamuk koyan el, içindeki kesekâğıdıyla birlikte kulağa gidiyordu.

const AVUC := Vector3(0.0, -0.034, -0.062)      # avucun ortası, derinin biraz üstü (HandRig'in avuç uzayı)


static func al(p: Player, nesne: Node3D = null) -> Callable:
	var rg: HandRig = p.rig
	var eski := rg.grip if rg else "open"
	p.stow_hands(true)
	if rg:
		rg.pose("open")
		if nesne:
			rg.attach(nesne)
			nesne.position = AVUC
	elif nesne:
		p.hand.add_child(nesne)
	var bitti := [false]
	return func() -> void:
		if bitti[0]:
			return
		bitti[0] = true
		if is_instance_valid(nesne):
			nesne.queue_free()
		if not is_instance_valid(p):
			return
		if is_instance_valid(rg) and rg.grip == "open":      # bu arada başka eşya alındıysa tutuşuna karışılmaz
			rg.pose(eski)
		p.stow_hands(false)
