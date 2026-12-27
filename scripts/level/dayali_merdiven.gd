extends RefCounted
## DAYALI MERDİVEN: duvara dayalı Ladder'ın dibini bir kişi iki eliyle tutar; dayandığı yer çökünce merdiven duvar boyunca yana
## devrilir, düz yatar, bir daha tırmanılmaz. yan: +1 / -1 (merdivenin yerel x'i: hangi dikme, hangi yana).
## Örnek:  DayaliMerdiven.tut(kisi, merdiven, -1.0)  ·  DayaliMerdiven.birak(kisi)  ·  await DayaliMerdiven.devir(merdiven, 1.0)
## Ayar:   AYAR tablosu (tut ve devir'in son değişkeniyle değişir). Zemin merdivenin dibinde düz sayılır.

const AYAR := {
	"ara": 0.42,               # tutanın göğsüyle dikme arası (m)
	"el": [1.02, 1.42],        # iki elin yerden yüksekliği (m)
	"dus_sn": 0.95, "yat_sn": 0.3,      # duvar boyunca kayış, sonra yüzüstü devriliş
	"ses": "merdiven", "gicirti": "wood_creak", "toz": 0.7,
	"aninda": false,           # kararmada: yerde yatar bulunur
}


static func _xf(m: Ladder) -> Transform3D:
	return m.global_transform if m.is_inside_tree() else m.transform


## Dikmenin yerden h yukarıdaki yeri (merdivenin yereli)
static func _dikme(m: Ladder, yan: float, h: float) -> Vector3:
	var e := deg_to_rad(m.tilt)
	return Basis.from_euler(Vector3(-e, 0, 0)) * Vector3(yan * Ladder.WIDTH * 0.5, h / cos(e), 0)


## Tutan kişinin duracağı yer (merdiven kurulmadan da sorulur: kişi önce oraya yürür)
static func yer(m: Ladder, yan := 1.0, degis := {}) -> Vector3:
	var a := AYAR.merged(degis, true)
	var xf := _xf(m)
	var el: Array = a["el"]
	var p := xf * _dikme(m, yan, (float(el[0]) + float(el[1])) * 0.5)
	p += xf.basis.x.normalized() * yan * float(a["ara"])
	return Vector3(p.x, xf.origin.y, p.z)


static func tut(kisi: Node3D, m: Ladder, yan := 1.0, degis := {}) -> void:
	if not is_instance_valid(kisi) or not is_instance_valid(m):
		return
	var a := AYAR.merged(degis, true)
	var bak := -_xf(m).basis.x.normalized() * yan
	kisi.global_position = yer(m, yan, degis)
	kisi.rotation.y = atan2(bak.x, bak.z)
	if "look_target" in kisi:
		kisi.set("look_target", null)
	var el: Array = a["el"]
	var ust := Basis.from_euler(Vector3(-deg_to_rad(m.tilt), 0, 0)) * Vector3.UP
	Stage.grip_hold(kisi, m, [_dikme(m, yan, el[0]), _dikme(m, yan, el[1])], -1.0, 0.0, {"eksen": ust, "r": Ladder.DIKME_R})


static func birak(kisi: Node3D) -> void:
	Stage.grip_release(kisi)


static func devir(m: Ladder, yan := 1.0, degis := {}) -> void:
	if not is_instance_valid(m) or not m.is_inside_tree():
		return
	var a := AYAR.merged(degis, true)
	if m.is_in_group("ladder"):
		m.remove_from_group("ladder")
	var p := m.get_tree().get_first_node_in_group("player") as Player
	if p and p.ladder == m:
		p.ladder = null
	for cs in m.find_children("*", "CollisionShape3D", true, false):
		(cs as CollisionShape3D).set_deferred("disabled", true)
	var ilk := m.global_transform
	var on := Vector3(ilk.basis.z.x, 0, ilk.basis.z.z).normalized()
	var yana := Vector3(ilk.basis.x.x, 0, ilk.basis.x.z).normalized() * yan
	var mil := ilk.origin + yana * Ladder.WIDTH * 0.5      # düşen yandaki dikmenin dibi: yerden ayrılmaz, yere de gömülmez
	var y1 := signf(on.cross(Vector3.UP).dot(yana)) * PI * 0.5
	var uzun := (Basis(on, y1) * m.up_dir()).normalized()
	var y2 := signf(uzun.cross(Vector3.UP).dot(on)) * PI * 0.5
	var ciz := func(u: float) -> void:
		if is_instance_valid(m):
			var d := Basis(uzun, y2 * clampf(u - 1.0, 0.0, 1.0)) * Basis(on, y1 * clampf(u, 0.0, 1.0))
			m.global_transform = Transform3D(d * ilk.basis, mil + d * (ilk.origin - mil) + Vector3.UP * Ladder.DIKME_R * minf(u, 1.0))
	if a["aninda"]:
		ciz.call(2.0)
		return
	Audio.sfx_at(a["gicirti"], m, -3.0, 0.9)
	var tw := m.create_tween()
	tw.tween_method(ciz, 0.0, 1.0, float(a["dus_sn"])).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: Audio.sfx_at(a["ses"], m, -4.0, 0.96))
	tw.tween_method(ciz, 1.0, 2.0, float(a["yat_sn"])).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		Audio.sfx_at(a["ses"], m, -9.0, 1.08)
		Vfx.dust(m.get_parent(), mil + uzun * m.height * 0.7 + Vector3(0, 0.15, 0), float(a["toz"])))
	await tw.finished
