extends Node3D
## AYAKTA DİZ ÖLÇÜSÜ (ekransız): kadro modelleri öbek öbek ayakta bekler (5 sn) ve konuşur (8 sn); kalça-diz-bilek bükümü ve kalçanın ayaklara göre yeri.
## Godot --headless --fixed-fps 30 res://tests/_cevre/diz_olc.tscn -- [--kim=gagarin,sezar] [--obek=20]
## Satır: DIZ model | dinlenme sapması sol/sağ | bos ve konus: iki dizin ortanca ve %95'i (öne görünen büküm, derece), iki diz birden >12° olan kare %'si, kalça öne (cm)
const VERI := preload("res://scripts/npc/g_deri_durus_veri.gd")
const BOS := 5.0
const SOZ := 7.0
var kim: Array = []
var obek := 20
var iz := false      # kare kare döküm
var ks: Array = []
var olc := {}
var t := 0.0
var sira := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kim="): kim = Array(a.substr(6).split(","))
		elif a == "--iz": iz = true
		elif a.begins_with("--obek="): obek = a.substr(7).to_int()
	if kim.is_empty():
		kim = VERI.M.keys()
	process_priority = -1000
	Props.solid(self, Vector3(80, 0.2, 80), Vector3(0, -0.1, 0), Color("a89c88"))
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 2.5, 12), Vector3(0, 1, 0))
	cam.current = true
	_kur()


func _kur() -> void:
	for p: Node in ks:
		p.queue_free()
	ks.clear()
	t = 0.0
	for i in mini(obek, kim.size() - sira):
		var p := Person.new({"coat": Color("7a5a3a"), "hat": "none", "seed": (sira + i) * 7 + 3})
		p.set_meta("gderi_model", kim[sira + i])
		p.set_meta("no_chat", true)
		p.position = Vector3((i % 10 - 4.5) * 1.3, 0, -float(i / 10) * 1.6)
		add_child(p)
		ks.append(p)
	sira += ks.size()


func _process(delta: float) -> void:
	t += delta
	for p: Person in ks:
		p.talking = t > BOS
		var g = p.get_node_or_null("GDeri")
		if g == null or g.skel == null or t < 1.0 or absf(t - BOS) < 0.5:
			continue
		var sk: Skeleton3D = g.skel
		var gx := p.global_transform.affine_inverse() * sk.global_transform
		var ad: String = p.get_meta("gderi_model")
		var o: Dictionary = olc.get_or_add(ad, {"din": [0.0, 0.0], "b": [[], []], "k": [[], []], "bi": [0, 0], "bn": [0, 0], "h": [[], []]})
		var h := 1 if t > BOS else 0
		var bil := Vector3.ZERO
		var kal := Vector3.ZERO
		var iki := true
		for z: Dictionary in g._zincir:
			if z["tur"] != "bacak":
				continue
			var s := 0 if z["yan"] == "l" else 1      # "l" zinciri kişinin anatomik sağı olabilir: kemik adından değil zincirden
			var a := (gx * sk.get_bone_global_pose(z["kem"][0])).origin
			var b := (gx * sk.get_bone_global_pose(z["kem"][1])).origin
			var c := (gx * sk.get_bone_global_pose(z["kem"][2])).origin
			bil += c * 0.5
			kal += a * 0.5
			var u := (c - a).normalized()
			var pl := (b - a) - u * (b - a).dot(u)
			var on := pl.dot((Vector3.BACK - u * u.z).normalized()) / maxf(pl.length(), 1e-6)
			var aci := rad_to_deg((b - a).angle_to(c - b)) * on      # yalnız öne payı (bacağın doğuştan yana eğriliği büküm değil)
			if g._diz_din.has(ad):
				o["din"][s] = rad_to_deg((g._diz_din[ad][s] as Vector2).x)
			aci -= float(o["din"][s])
			(o["b" if h == 0 else "k"][s] as Array).append(aci)
			iki = iki and aci > 12.0
		o["bn"][h] += 1
		if iz and Engine.get_process_frames() % 5 == 0:
			var ga = g._ga
			var u2 := ""
			for s in 2:
				var y := "L_" if s == 0 else "R_"
				var a := (gx * sk.get_bone_global_pose(sk.find_bone(y + "Thigh"))).origin
				var c := (gx * sk.get_bone_global_pose(sk.find_bone(y + "Foot"))).origin
				u2 += " %s aci=%.1f hdf=%.1f kal=(%.3f,%.3f,%.3f) bil=(%.3f,%.3f,%.3f)" % [y, float((o["b" if h == 0 else "k"][s] as Array)[-1]), rad_to_deg(float(ga.diz_h[s])), a.x, a.y, a.z, c.x, c.y, c.z]
			print("IZ %s t=%.2f u=%.2f a=%.2f w2k=%.2f wa=%s an=%s pel=%.4f inis=%.4f pt=%s%s" % [ad, t, g._durus_u, g._durus_a, g._w2k, g.get("_wa"), g._anim, ga.pel, ga.durus_inis, ga.dbg_pel, u2])
		o["bi"][h] += int(iki)
		(o["h"][h] as Array).append((kal.z - bil.z) * 100.0)
	if t >= BOS + SOZ:
		_yaz()
		if sira >= kim.size():
			print("DIZ BITTI ", sira)
			OS.kill(OS.get_process_id())
		else:
			_kur()


func _p(a: Array, r: float) -> float:
	if a.is_empty():
		return 0.0
	a.sort()
	return a[clampi(int(r * a.size()), 0, a.size() - 1)]


func _yaz() -> void:
	for ad: String in olc:
		var o: Dictionary = olc[ad]
		var s := "DIZ %-24s din %5.1f %5.1f" % [ad, o["din"][0], o["din"][1]]
		for h in 2:
			var d: Array = o["b" if h == 0 else "k"]
			s += " | %s %5.1f %5.1f p95 %5.1f %5.1f iki %3d%% kalca %5.1f" % ["bos" if h == 0 else "soz", _p(d[0], 0.5), _p(d[1], 0.5), _p(d[0], 0.95), _p(d[1], 0.95), 100 * o["bi"][h] / maxi(o["bn"][h], 1), _p(o["h"][h], 0.5)]
		print(s)
	olc.clear()
