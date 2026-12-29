extends RefCounted
## GÖVDE DEVRİ: göz önünde kişi değişmesin (sahibinin "askerler saliselik yok oluyor" şikâyeti).
## Eskiden dövüşe kalkan asker gizlenip yerine yeni bir Duelist gövdesi kuruluyor, dövüş bitince o silinip asker geri
## görünüyordu: yüzü, giysisi, boyu bir karede değişiyordu. Şimdi askerin KENDİ gövdesi düellocuya verilir (al), dövüş
## bitince aynı gövde yerine döner (birak). Person da Soldier da olur: ikisi de Rig ile yürür.
##
## Dövüş sürerken gövde Duelist'in çocuğudur (get_parent() is Duelist): kişiyi her kare yürüten düzenek onu atlamalı.
## Duelist silinirse (ceset kalkar, sahne temizlenir) gövde gizli olarak eski yerine döner: bölümün elindeki başvuru
## silinmiş nesneye dönüşmez (Duelist._notification).

const DON := 0.35                  # dövüş duruşundan dinlenmeye, elden bırakılan eşyanın ele dönüşü (sn)
const ISARET := ["no_talk", "no_chat", "no_yield", "armed", "tool_armed"]
const KILICLAR := ["sword", "spathion"]


## Gövdeyi düellocuya verir. n sahnede, d henüz sahnede değil (çağıran hemen ardından ekler; aynı kare).
static func al(d: Duelist, n: Node3D, sahne: Node3D) -> void:
	var rg: Rig = n.get("rig")
	var k := {"ana": n.get_parent(), "yer": n.transform, "is": str(n.get("activity" if n is Person else "pose")),
		"kalkan": rg.arm_shield if rg else null, "meta": {}, "dongu": [], "esya": [], "alet": []}
	for m: String in ISARET:
		if n.has_meta(m):
			k["meta"][m] = n.get_meta(m)
	# Askerin kendi işi (ok atma, mızrak dürtme, nişan) dövüş boyunca durur
	for c in n.get_children():
		if c.is_in_group("sur_dongu") or c.is_in_group("nisanci"):
			k["dongu"].append([c, c.process_mode])
			c.process_mode = Node.PROCESS_MODE_DISABLED
	# İş aleti iş değişince silinir: dizisi boşaltılır, dönüşte geri verilir
	var alet = n.get("_tools")
	if alet is Array:
		for t in alet:
			if is_instance_valid(t):
				k["alet"].append(t)
		(alet as Array).clear()
	_elindekiler(n, rg, k, sahne)
	n.set("look_target", null)
	n.set("talking", false)
	n.set("chatting", false)
	if n is Person:
		(n as Person).set_activity("")
	else:
		n.set("pose", "stand")
		if rg:
			rg.activity = ""
	(k["ana"] as Node).remove_child(n)
	d.add_child(n)
	n.transform = Transform3D(Basis.IDENTITY.scaled(n.scale), Vector3.ZERO)
	n.set_meta("no_talk", true)
	d.devir = k
	d.devralindi = true


## Elindeki kılıç ve kalkan gizlenir (düellocununki aynı yere gelir); mızrak, yay, meşale, iş aleti yere düşer
static func _elindekiler(n: Node3D, rg: Rig, k: Dictionary, sahne: Node3D) -> void:
	if rg == null:
		return
	var liste: Array = (k["alet"] as Array).duplicate()
	for el: Node3D in [rg.elbow_r, rg.elbow_l]:
		if el == null:
			continue
		for c in el.get_children():
			if c is Node3D and not c in liste and (c == rg.arm_shield or c.has_meta("esya_tur") or c.has_meta("tool_kind")):
				liste.append(c)
	var i := 0
	for e: Node3D in liste:
		var tur := str(e.get_meta("esya_tur", ""))
		var yerel: Transform3D = e.get_meta("rest") if e.has_meta("rest") else e.transform      # mızrak dürtme pozundaysa dinlenme yeri
		k["esya"].append([e, e.get_parent(), yerel, e.visible])
		if not e.visible:
			continue
		if e == rg.arm_shield or tur in KILICLAR or not is_instance_valid(sahne):
			e.visible = false
			continue
		var xf := e.global_transform
		e.get_parent().remove_child(e)
		sahne.add_child(e)
		e.global_transform = xf
		_dusur(e, n, 1.0 if i % 2 == 0 else -1.0)
		i += 1
	rg.arm_shield = null


## Eşya elden bırakılıp yana, yere yatar (sapı yatay)
static func _dusur(e: Node3D, n: Node3D, yan: float) -> void:
	var yer := n.global_position + n.global_basis.x.normalized() * 0.7 * yan
	yer.y = n.global_position.y + 0.05
	var q0 := e.global_basis.orthonormalized().get_rotation_quaternion()
	var q1 := (Basis(Vector3.UP, n.global_rotation.y + 0.5 * yan) * Basis(Vector3.RIGHT, PI / 2.0)).get_rotation_quaternion()
	var olcek := e.global_basis.get_scale()
	var bas := e.global_position
	var tw := e.create_tween()
	tw.tween_method(func(t: float):
		e.global_transform = Transform3D(Basis(q0.slerp(q1, t)).scaled(olcek), bas.lerp(yer, t)), 0.0, 1.0, 0.45).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): Audio.sfx_at("kick_metal", e, -18.0))


## Gövdeyi eski düzenine geri verir. hemen: sahne değişiyor (kararma, ışınlama), geçişsiz, eski yerine. Yoksa bulunduğu yerden
## son adımı kendi atar, kılıcını kaldırır, bıraktığını alır, işine döner. gizle: ölen/silinen düellocunun gövdesi (görünmez döner).
## yer_kalsin: eski yerine gitmez, bulunduğu yerde kalır. Düellocuyu silmek çağırana kalır.
static func birak(d: Duelist, hemen := false, gizle := false, yer_kalsin := false) -> Node3D:
	var k: Dictionary = d.devir
	d.devir = {}
	var n := d.body
	if k.is_empty() or not is_instance_valid(n) or n.get_parent() != d:
		return null
	var rg: Rig = n.get("rig")
	var ana: Node = k["ana"] if is_instance_valid(k["ana"]) else null
	if ana == null or not ana.is_inside_tree() or ana.is_queued_for_deletion():
		ana = d.get_parent()
		k["yer"] = (ana as Node3D).global_transform.affine_inverse() * n.global_transform if ana is Node3D else n.global_transform
	if ana == null:
		return null
	d.set_process(false)
	var xf := n.global_transform
	d.remove_child(n)
	ana.add_child(n)
	n.global_transform = xf
	d.body = null
	if gizle:
		n.visible = false
		n.process_mode = Node.PROCESS_MODE_DISABLED
		return n
	d.silahlari_kaldir()
	if rg:
		rg.arm_shield = null
	if hemen:
		if not yer_kalsin:
			n.transform = k["yer"]
		_isine_don(n, rg, k, true)
		return n
	n.set_meta("devir_donuyor", true)      # bu arada yeniden dövüşe çağrılmaz (Melee._eligible)
	var hedef: Transform3D = n.transform if yer_kalsin else k["yer"]
	var bas := n.transform
	var q0 := bas.basis.orthonormalized().get_rotation_quaternion()
	var q1 := hedef.basis.orthonormalized().get_rotation_quaternion()
	var olcek: Vector3 = (k["yer"] as Transform3D).basis.get_scale()
	var eklem := _eklemler(rg)
	var sure := maxf(DON, bas.origin.distance_to(hedef.origin) / 1.6)
	var tw := n.create_tween()
	tw.tween_method(func(t: float):
		if not yer_kalsin:      # yerinde kalanı bölüm hemen yürütebilir
			n.transform = Transform3D(Basis(q0.slerp(q1, t)).scaled(olcek), bas.origin.lerp(hedef.origin, t))
		var e := clampf(t * sure / DON, 0.0, 1.0)
		for j: Array in eklem:
			(j[0] as Node3D).quaternion = (j[1] as Quaternion).slerp(j[2], e)
			(j[0] as Node3D).position = (j[3] as Vector3).lerp(j[4], e), 0.0, 1.0, sure)
	tw.tween_callback(func(): _isine_don(n, rg, k, false))
	return n


## Düellocunun gövdesi (devralınmış ya da kendisinin) bulunduğu yerde serbest bir kişi olur: çekilen rakibi bölüm kendi yürütür.
## Kılıcı, kalkanı kalkar. Düellocu boş kalır (gizlemek, silmek çağıranın).
static func serbest(d: Duelist) -> Node3D:
	if not is_instance_valid(d.body) or d.body.get_parent() != d:
		return null
	if d.devir.is_empty():
		d.devir = {"ana": d.get_parent(), "yer": d.body.transform, "is": "" if d.body is Person else "stand", "kalkan": null,
			"meta": {}, "dongu": [], "esya": [], "alet": []}
	return birak(d, false, false, true)


## Dövüşten sonra dönülecek yer (dünya noktası); verilmezse kalktığı yer
static func yeni_yer(d: Duelist, yer: Vector3) -> void:
	var ana: Node = d.devir.get("ana")
	if ana is Node3D:
		var t: Transform3D = d.devir["yer"]
		t.origin = (ana as Node3D).to_local(yer)
		d.devir["yer"] = t


## Dövüş klibinin yazdığı eklemler ve dinlenme duruşları: [düğüm, şimdiki dönüş, dinlenme dönüşü, şimdiki yer, dinlenme yeri]
static func _eklemler(rg: Rig) -> Array:
	var out := []
	if rg == null:
		return out
	for a: Array in [[rg.body, 0.0], [rg.head, 0.0], [rg.arm_r, rg.arm_rest_z], [rg.arm_l, -rg.arm_rest_z], [rg.elbow_r, 0.0],
			[rg.elbow_l, 0.0], [rg.leg_r, 0.0], [rg.leg_l, 0.0], [rg.knee_r, 0.0], [rg.knee_l, 0.0]]:
		var j: Node3D = a[0]
		if j == null:
			continue
		out.append([j, j.basis.orthonormalized().get_rotation_quaternion(), Quaternion(Vector3.BACK, float(a[1])), j.position,
			Vector3.ZERO if j == rg.body else j.position])
	return out


static func _isine_don(n: Node3D, rg: Rig, k: Dictionary, hemen: bool) -> void:
	if not is_instance_valid(n):
		return
	if hemen:
		for j: Array in _eklemler(rg):
			(j[0] as Node3D).quaternion = j[2]
			(j[0] as Node3D).position = j[4]
	if n.has_meta("devir_donuyor"):
		n.remove_meta("devir_donuyor")
	if k.has("spk_gecici") and n.has_meta("spk"):
		n.remove_meta("spk")
	for m: String in ISARET:
		if (k["meta"] as Dictionary).has(m):
			n.set_meta(m, k["meta"][m])
		elif n.has_meta(m):
			n.remove_meta(m)
	if rg:
		rg.lock = maxi(0, rg.lock - 1)
	if n is Person:
		(n as Person).set_activity(k["is"])
	else:
		n.set("pose", k["is"])
	# İşe dönen kişi aletini kendi yeniden kurduysa (yazan, yontan) saklanan fazladır
	var alet = n.get("_tools")
	var yeni: bool = alet is Array and not (alet as Array).is_empty()
	for e: Array in k["esya"]:
		var es = e[0]
		if not is_instance_valid(es):
			continue
		if es in k["alet"] and yeni:
			(es as Node).queue_free()
			continue
		if not is_instance_valid(e[1]):
			(es as Node).queue_free()
			continue
		_ele_al(es, e[1], e[2], hemen)
		if rg and e[3]:
			rg.elde_goster(es, true)
		else:
			(es as Node3D).visible = e[3]
	if alet is Array and not yeni:
		for t in k["alet"]:
			if is_instance_valid(t) and not (t as Node).is_queued_for_deletion():
				(alet as Array).append(t)
	if n is Soldier and rg:
		n.set("_tool_act", rg.activity)
	if rg:
		rg.arm_shield = k["kalkan"] if is_instance_valid(k["kalkan"]) else null
	for c: Array in k["dongu"]:
		if is_instance_valid(c[0]):
			(c[0] as Node).process_mode = c[1]


## Yerdeki (ya da gizli duran) eşya eski elinde, eski yerinde
static func _ele_al(e: Node3D, el: Node3D, yerel: Transform3D, hemen: bool) -> void:
	if e.get_parent() == el:
		e.transform = yerel
		return
	var xf := e.global_transform
	e.get_parent().remove_child(e)
	el.add_child(e)
	if hemen or not el.is_inside_tree():
		e.transform = yerel
		return
	e.global_transform = xf
	var bas := e.transform
	var tw := e.create_tween()
	tw.tween_method(func(t: float): e.transform = bas.interpolate_with(yerel, t), 0.0, 1.0, DON)


## Oyuncunun kamerası bu kişiyi (ayakta gövde boyu) görüyor mu: kadrajda, 45 m içinde, arada duvar yok, ekran karartılmamış
static func goruluyor(n: Node3D) -> bool:
	return n.is_visible_in_tree() and yer_goruluyor(n, n.global_position)


## Gizli bekleyen kişi sahneye göz önünde "pat" diye girmez: duracağı yer görülmediği ilk an yerini alır (kamera başka yere bakarken,
## ekran karartılmışken, arada duvar varken). en_cok saniye dolarsa beklemez. Kullanım: DEVIR.gir(kisi, yer, yaw) (await gerekmez).
static func gir(n: Node3D, yer: Vector3, yaw: float, en_cok := 8.0) -> void:
	var t := 0.0
	while is_instance_valid(n) and n.is_inside_tree() and not n.visible:
		if t >= en_cok or GameState.autotest or not yer_goruluyor(n, yer):
			n.global_position = yer
			n.global_rotation.y = yaw
			n.visible = true
			return
		await n.get_tree().process_frame
		if is_instance_valid(n) and n.is_inside_tree() and not n.get_tree().paused:
			t += n.get_process_delta_time()


static func yer_goruluyor(ctx: Node3D, yer: Vector3, menzil := 45.0) -> bool:
	if not ctx.is_inside_tree():
		return false
	var cam := ctx.get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(yer) > menzil:
		return false
	var h := ctx.get_tree().get_first_node_in_group("hud") as Hud
	if h != null and h.is_faded():
		return false
	var space := ctx.get_world_3d().direct_space_state
	var yan := cam.global_basis.x * 0.35
	for o: Vector3 in [Vector3(0, 0.3, 0), Vector3(0, 1.1, 0), Vector3(0, 1.75, 0), Vector3(0, 1.1, 0) + yan, Vector3(0, 1.1, 0) - yan]:
		var p := yer + o
		if not cam.is_position_in_frustum(p):
			continue
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, p, 1))
		if hit.is_empty() or p.distance_to(hit["position"]) < 0.5 or hit["collider"] is CharacterBody3D:
			return true
	return false
