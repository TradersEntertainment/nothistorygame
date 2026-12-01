extends Node3D
## G25 el ölçütü: give_tool / equip / carry / hold_item sonrası eşyanın en yakın noktası modelin avucuna < 6 cm.
## godot --headless --path . res://tests/_karakter/el_esya.tscn   (çıktı: ELESYA ... ve ELESYA SONUC hata=N)
## Avuç: modelin el kemiği başından kemik doğrultusunda 9 cm'lik parça (parmak kemiği yok). Eşya: kişinin dirsek/bilek
## pivotuna sonradan takılan görünür ağlar (bebeğin gizli ağları sayılmaz). Kol erimi dışındaki uzun eşyada el eksen
## boyunca tutar (g_deri.gd _tutus).

const ESIK := 0.06

var _hata := 0
var _olcum := 0


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var kurgu: Array = []
	var x := -8.0
	for k in ["hammer", "axe", "shovel", "broom", "ladle", "saw", "brush", "bucket", "pickaxe", "knife"]:
		kurgu.append(["P_helm", "tool", k, x])
		x += 1.3
	for k in ["lamp", "cross", "pick", "rod", "spear", "bow", "shield", "spear_shield", "censer"]:
		kurgu.append(["P_helm", "equip", k, x])
		x += 1.3
	for k in ["spear", "sword", "shield", "sword_shield", "bow", "torch", "axe"]:
		kurgu.append(["S_bork", "equip", k, x])
		x += 1.3
	for k in ["shovel", "hammer", "axe"]:
		kurgu.append(["S_bork", "tool", k, x])
		x += 1.3
	for k in ["crate", "sack"]:
		kurgu.append(["P_bork", "carry", k, x])
		x += 1.3
	kurgu.append(["P_urban", "tool", "hammer", x])
	x += 1.3
	kurgu.append(["P_emperor", "hold", "scroll", x])
	var kisiler: Array = []
	for kr: Array in kurgu:
		var n: Node3D
		match kr[0]:
			"P_helm":
				n = Person.new({"hat": "helm", "coat": Color("6a4030")})
			"P_bork":
				n = Person.new({"hat": "bork", "coat": Color("b3262d")})
			"P_urban":
				n = Person.new({"face": "urban", "coat": Color("6a4a2a")})
				n.set_meta("spk", "SPK_URBAN")
			"P_emperor":
				n = Person.new({"face": "emperor", "hat": "kamelaukion", "coat": Color("5a2a6a")})
				n.set_meta("spk", "SPK_EMPEROR")
			_:
				n = Soldier.new(Color("b3262d"), "stand", "bork")
		add_child(n)
		n.position = Vector3(kr[3], 0, 0)
		kisiler.append([n, kr])
	for i in 3:
		await get_tree().process_frame
	for e: Array in kisiler:
		var n: Node3D = e[0]
		var kr: Array = e[1]
		match kr[1]:
			"tool":
				n.give_tool(kr[2])
			"equip":
				n.equip(kr[2])
			"carry":
				n.carry(kr[2])
			"hold":
				var it := Node3D.new()
				Props.cyl(it, 0.03, 0.3, Vector3.ZERO, Color("e8dcc0"), Vector3(0, 0, 90), 8)
				n.rig.hold_item(it)
	# Ölçüm: birkaç anda (iş döngüsü sürerken)
	for tur in 4:
		for i in 25:
			await get_tree().process_frame
		for e: Array in kisiler:
			_olc(e[0], e[1], tur)
	print("ELESYA SONUC olcum=%d hata=%d esik=%.2f" % [_olcum, _hata, ESIK])
	get_tree().quit(1 if _hata > 0 else 0)


func _olc(n: Node3D, kr: Array, tur: int) -> void:
	var g := n.get_node_or_null("GDeri")
	if g == null or not g.giyili():
		print("ELESYA %s %s %s: model yok" % kr.slice(0, 3))
		return
	for yan in ["l", "r"]:
		var el: Node3D = g.rig.elbow_l if yan == "l" else g.rig.elbow_r
		var vs := PackedVector3Array()
		var wr := el.get_node_or_null("Wrist")
		for c in el.get_children() + (wr.get_children() if wr else []):
			if c == wr or not c is Node3D or not (c as Node3D).visible or c.has_meta("not_held"):
				continue
			var ms: Array = ([c] if c is MeshInstance3D else []) + c.find_children("*", "MeshInstance3D", true, false)
			for m in ms:
				var mi := m as MeshInstance3D
				if not mi.is_visible_in_tree() or g._gizli.has(mi) or mi.mesh == null:
					continue
				for si in mi.mesh.get_surface_count():
					vs.append_array(_ucgenler(mi, si))
		# İki el arası yük (carry): yük kişinin gövdesinde, iki elin arasında
		if kr[1] == "carry" and n.get("_carried") != null:
			var cr: Node3D = n.get("_carried")
			for m in cr.find_children("*", "MeshInstance3D", true, false) + ([cr] if cr is MeshInstance3D else []):
				var mi := m as MeshInstance3D
				for si in mi.mesh.get_surface_count():
					vs.append_array(_ucgenler(mi, si))
		if vs.is_empty():
			continue
		var avuc: Array = g.avuc(yan)
		var a: Vector3 = avuc[0]
		var b: Vector3 = avuc[1]
		# Eşyanın yüzeyine en yakın nokta: üçgen kenarları ile avuç parçası arası (uzun sapın ortasında köşe yok)
		var en := 1e9
		for k in range(0, vs.size() - 2, 3):
			for e in 3:
				var p: Vector3 = vs[k + e]
				var q: Vector3 = vs[k + (e + 1) % 3]
				var cp := Geometry3D.get_closest_points_between_segments(a, b, p, q)
				en = minf(en, cp[0].distance_to(cp[1]))
		_olcum += 1
		var kotu := en > ESIK
		if kotu:
			_hata += 1
		if kotu or tur == 3:
			print("ELESYA %s %s %s el=%s tur=%d katman=%d tutuyor=%s uzaklik=%.3f%s" % [kr[0], kr[1], kr[2], yan, tur, g.katman(), str(g.rig._holding), en, "  HATA" if kotu else ""])


## Ağın üçgenleri (dünya), üçer köşe
func _ucgenler(mi: MeshInstance3D, si: int) -> PackedVector3Array:
	var arr := mi.mesh.surface_get_arrays(si)
	var v: PackedVector3Array = mi.global_transform * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var ix = arr[Mesh.ARRAY_INDEX]
	var o := PackedVector3Array()
	if ix == null or (ix as PackedInt32Array).is_empty():
		return v
	for i in ix:
		o.append(v[i])
	return o
