extends Node3D
## Sahibi (23 Aralık): "bu adam niye kalkanı dışından tutuyor" (41o Hızır). Kalkanlı her kişi türü × dövüş klibi: ön,
## yan, üst kare + ölçü. Satır: KALKANOLC tur= model= klip= f= on=<ön yüzün önünde kalan kol örneği/9> en_on=<cm> el=<cm>
## (en_on: ön kol–avuç çizgisinin kalkan orta yüzeyinden öne taşması; el: avuç ortasının tutamağa uzaklığı)
const GDeri := preload("res://scripts/npc/g_deri.gd")
const Kavrama := preload("res://scripts/npc/kavrama.gd")
## [ad, kurulum, tip/şapka, kuşanma]
const TURLER := [
	["hizir", "D", {"coat": Color("2f5fa8"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "beard": false}, "kilij"],
	["yeniceri", "D", {"coat": Color("8a2b22"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true}, "kilij"],
	["sarikli", "D", {"coat": Color("6a4a3a"), "pants": Color("e8e0d0"), "hat": "turban", "mustache": true}, "kilij"],
	["bizans", "D", {"coat": Color("7a2a24"), "pants": Color("3a2a22"), "hat": "helm", "beard": true}, "spathion"],
	["leon", "D", {"coat": Color("7a2a24"), "pants": Color("3a2a22"), "hat": "helm", "spk": "SPK_LEON"}, "spathion"],
	["s_muhafiz", "S", "biz_muhafiz", "sword_shield"],
	["s_mizrakci", "S", "biz_mizrakci", "spear_shield"],
	["s_ceneviz", "S", "ceneviz_asker", "sword_shield"],
	["s_yeniceri", "S", "asker_yeniceri", "sword_shield"],
]
var _kam: Camera3D

func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v

func _ucgenler(kok: Node3D, model: Node3D) -> PackedVector3Array:
	var o := PackedVector3Array()
	for c in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var xf := kok.global_transform.affine_inverse() * mi.global_transform
		for v in mi.mesh.get_faces():
			o.append(xf * v)
	return o

## (x, y)'de kalkanın orta yüzeyi (yerel z) ya da INF
func _yuzey(t: PackedVector3Array, p: Vector3) -> float:
	var lo := INF
	var hi := -INF
	for i in range(0, t.size(), 3):
		var a := t[i]; var b := t[i + 1]; var c := t[i + 2]
		if p.x < minf(a.x, minf(b.x, c.x)) or p.x > maxf(a.x, maxf(b.x, c.x)) or p.y < minf(a.y, minf(b.y, c.y)) or p.y > maxf(a.y, maxf(b.y, c.y)):
			continue
		var d := (b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y)
		if absf(d) < 1e-12:
			continue
		var u := ((b.y - c.y) * (p.x - c.x) + (c.x - b.x) * (p.y - c.y)) / d
		var v := ((c.y - a.y) * (p.x - c.x) + (a.x - c.x) * (p.y - c.y)) / d
		if u < 0.0 or v < 0.0 or u + v > 1.0:
			continue
		var z := u * a.z + v * b.z + (1.0 - u - v) * c.z
		lo = minf(lo, z)
		hi = maxf(hi, z)
	return (lo + hi) * 0.5 if hi > -INF else INF

func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler")
	if dir != "":
		DirAccess.make_dir_recursive_absolute(dir)
	var sec := _arg("turler").split(",", false)
	var klipler := _arg("klipler", "Idle_Shield_Loop,Sword_Block,Walk_Loop,Shield_OneShot").split(",", false)
	_kam = Camera3D.new()
	_kam.fov = 30.0
	add_child(_kam)
	_kam.current = true
	var ler: Array = []
	var x := 0.0
	for t: Array in TURLER:
		if not sec.is_empty() and not t[0] in sec:
			continue
		var k: Node3D
		var ust: Node3D
		if t[1] == "D":
			var look: Dictionary = (t[2] as Dictionary).duplicate()
			var spk := str(look.get("spk", ""))
			look.erase("spk")
			var d := Duelist.new(look, t[3], 0.4, true)
			if spk != "":
				d.body.set_meta("spk", spk)
			d.set_process(false)
			d.set_physics_process(false)
			ust = d
			k = d.body
		else:
			k = Soldier.new(Color("6a4030"), "stand", "bork" if t[2] == "asker_yeniceri" else "helm")
			k.set_meta("gderi_tip", t[2])
			ust = k
		add_child(ust)
		ust.position = Vector3(x, 0, 0)
		if t[1] == "S":
			k.call("equip", t[3])
		var an: LimbAnim = null
		if t[1] == "D":
			an = (ust as Duelist).anim
		else:
			(k.get("rig") as Rig).lock += 1
			an = LimbAnim.new()
			k.add_child(an)
			an.bind(k.get("rig"))
		ler.append([t, k, x, an])
		x += 5.0
	for kl: String in klipler:
		for e: Array in ler:
			(e[3] as LimbAnim).play(kl)
		for f in 46:
			_kam.position = Vector3(x * 0.5 - 2.5, 1.4, 9.0)
			_kam.look_at(Vector3(x * 0.5 - 2.5, 1.0, 0))
			await get_tree().process_frame
			if f in [14, 24, 34, 45]:
				for e: Array in ler:
					_olc(e, kl, f)
		if dir == "":
			continue
		for e: Array in ler:
			var hx: float = e[2]
			var i := 0
			for v: Vector3 in [Vector3(0.4, 1.35, 3.6), Vector3(-3.4, 1.35, 0.9), Vector3(-1.2, 3.4, 1.9)]:
				_kam.position = Vector3(hx, 0, 0) + v
				_kam.look_at(Vector3(hx, 1.05, 0.1))
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/%s_%s_%d.jpg" % [dir, e[0][0], kl, i], 0.92)
				i += 1
	get_tree().quit()

func _olc(e: Array, kl: String, f: int) -> void:
	var k: Node3D = e[1]
	var g = k.get_node_or_null("GDeri")
	var rig: Rig = k.get("rig")
	if g == null or not g.giyili() or rig.arm_shield == null:
		print("KALKANOLC tur=%s YOK" % e[0][0])
		return
	var n: Node3D = rig.arm_shield
	if n.has_meta("esya_kok") and is_instance_valid(n.get_meta("esya_kok")):
		n = n.get_meta("esya_kok")
	if not n.has_meta("gderi_silah"):
		print("KALKANOLC tur=%s modelsiz" % e[0][0])
		return
	if not n.has_meta("kk_uc"):
		n.set_meta("kk_uc", _ucgenler(n, (n.get_meta("gderi_silah") as Array)[0]))
	var uc: PackedVector3Array = n.get_meta("kk_uc")
	var inv := n.global_transform.affine_inverse()
	for z: Dictionary in g._zincir:
		if z["tur"] != "kol" or z["yan"] != "l":
			continue
		var gx: Transform3D = g.skel.global_transform
		var om: Vector3 = inv * (gx * g.skel.get_bone_global_pose(z["kem"][0]).origin)
		var di: Vector3 = inv * (gx * g.skel.get_bone_global_pose(z["kem"][1]).origin)
		var bi: Vector3 = inv * (gx * g.skel.get_bone_global_pose(z["kem"][2]).origin)
		var av: Array = g.avuc("l")
		var au: Vector3 = inv * (av[1] as Vector3)
		var say := 0
		var en := -INF
		var sat := ""
		for i in 9:
			var p := di.lerp(bi, i / 6.0) if i <= 6 else bi.lerp(au, (i - 6) / 2.0)
			var zs := _yuzey(uc, p)
			if zs == INF:
				sat += " -"
				continue
			var s := (p.z - zs) * 100.0
			sat += " %.0f" % s
			en = maxf(en, s)
			if s > 0.0:
				say += 1
		var ht: Vector3 = Kavrama.TABLO["shield"]["nokta"]
		print("KALKANOLC tur=%s model=%s klip=%s f=%d on=%d en_on=%.1f el=%.1f omuz=%s dirsek=%s bilek=%s avuc=%s |%s" % [e[0][0], g.ad, kl, f, say, en,
			(bi.lerp(au, 0.7)).distance_to(ht) * 100.0, om.snapped(Vector3.ONE * 0.01), di.snapped(Vector3.ONE * 0.01), bi.snapped(Vector3.ONE * 0.01), au.snapped(Vector3.ONE * 0.01), sat])
