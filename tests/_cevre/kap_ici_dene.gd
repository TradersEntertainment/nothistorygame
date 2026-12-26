extends Node
## KapIci denemesi (görünmeden): kaba konan kişinin bacağı ve beli her yöne oynatılır, çizilen üçgenlerden kabın dışına taşan sayılır; parça kapalıyken ve açıkken.
## bash C:/oyun/arac/bassiz.sh res://tests/_cevre/kap_ici_dene.tscn [modeller=diyojen,galileo] [kesim=0.8 agiz=0.99 yaricap=0.27 dis=0.36] [bosta=1: eller boşta]
## dis: kabın ağzının altında giysinin geçmemesi gereken yarıçap (m). Sonuç satırı: KAPICI PASS / FAIL
## uzayan: ağzın üstünde, parçasız ağın aynı pozdaki ve ilk duruştaki boyunun 1,6 katından çok uzayan üçgen (dirseğin arkasından çıkan sivri kumaş ucu böyle yakalanır)
const KapIci := preload("res://scripts/npc/kap_ici.gd")
var _poz := ""
var _kirpilan := 0
var _ham := {}           # ağ düğümü -> parçadan önceki ağ
var _uzayan := 0
var _ilk_boy := {}       # ağ düğümü -> üçgen başına ilk duruştaki en uzun kenar (parçasız ağ)
var _poz_uzayan := []
const UZAYAN_SINIR := 3
var a := {"modeller": "diyojen,sokrates,galileo", "kesim": "0.8", "agiz": "0.99", "yaricap": "0.27", "dis": "0.36"}


func _ready() -> void:
	for s in OS.get_cmdline_user_args():
		var p := s.split("=", true, 1)
		if p.size() == 2:
			a[p[0]] = p[1]
	var iyi := true
	for m in str(a["modeller"]).split(",", false):
		var kapali: Vector2i = await _dene(m, false)
		var acik: Vector2i = await _dene(m, true)
		var gecti := acik.x == 0 and acik.y > 0 and kapali.y > acik.y and _uzayan <= UZAYAN_SINIR
		iyi = iyi and gecti
		print("KAPICI %s tasan ucgen kapali=%d acik=%d  cizilen kapali=%d acik=%d  uzayan=%s %s" % [m, kapali.x, acik.x, kapali.y, acik.y, _poz_uzayan, "PASS" if gecti else "FAIL"])
	# Oyunun kendi kurulum yolu: konuğu giydiren işlev küpü getirince parça da gelmeli (elle kurulmaz)
	for g: Array in [["dio", "SPK_DIOGENES"]]:
		var y: Vector2i = await _dene(g[1], true, g[0])
		var oldu := y.x == 0 and _kirpilan > 0 and _uzayan <= UZAYAN_SINIR
		iyi = iyi and oldu
		print("KAPICI oyundaki kurulum %s kirpilan=%d tasan=%d uzayan=%s %s" % [g[0], _kirpilan, y.x, _poz_uzayan, "PASS" if oldu else "FAIL"])
	print("KAPICI %s" % ("PASS" if iyi else "FAIL"))
	OS.kill(OS.get_process_id())


func _dene(model: String, acik: bool, kostum := "") -> Vector2i:
	var p := Person.new({})
	p.set_meta("gderi_model" if kostum == "" else "spk", model)
	add_child(p)
	if kostum != "":
		FigCostume.dress(kostum, p)
	if not a.has("bosta"):      # kapta duran kişinin oyundaki duruşu: bir eli ağızda, öbürü önünde bir şey tutar (kolu sarkan kişinin kolu kabın duvarından geçer)
		Stage.grip_hold(p, p, [Vector3(0.27, 1.36, 0.36), Vector3(-0.27, 1.0, 0.255)], -1.0, 0.0, {"eksenler": [Vector3(1, 0, 0.2), Vector3(0.68, 0, 0.73)], "r": 0.012})
	for t in 400:
		await get_tree().process_frame
		if p.get_node_or_null("GDeri") and p.get_node("GDeri").skel:
			break
	await get_tree().create_timer(0.5).timeout
	if p.get_node_or_null("GDeri") == null:
		print("KAPICI model kurulmadi ", model)
		return Vector2i(9999, 0)
	_ham = {}
	_uzayan = 0
	_ilk_boy = {}
	_poz_uzayan = []
	for n in p.get_node("GDeri").model.find_children("*", "MeshInstance3D", true, false):
		_ham[n] = n.mesh
	if acik and kostum == "":
		KapIci.kur(p, {"kesim": float(a["kesim"]), "agiz": float(a["agiz"]), "yaricap": float(a["yaricap"])})
	if acik:      # duruş oturunca uygulanır
		for t in 80:
			if p.get_node_or_null("KapIci") == null or int(p.get_node("KapIci").get("kirpilan")) > 0:
				break
			await get_tree().create_timer(0.25).timeout
	_kirpilan = int(p.get_node("KapIci").get("kirpilan")) if p.get_node_or_null("KapIci") else 0
	var g: Node = p.get_node("GDeri")
	if a.has("izle"):
		await _izle(p, g, acik)
	g.set_process(false)
	await get_tree().process_frame
	var sk: Skeleton3D = g.skel
	var tasan := 0
	var cizilen := 0
	var kok: Transform3D = p.global_transform.affine_inverse() * sk.global_transform
	# Boşta duran kişi ağırlığını 25 cm yana verebiliyor (kapta tutunan 6 cm): fazlası kumaşın kusuru değil, ölçüden çıkar
	var kal := kok * sk.get_bone_global_pose(sk.find_bone("Pelvis")).origin
	var faz := Vector2(kal.x, kal.z) - Vector2(kal.x, kal.z).limit_length(0.06)
	kok = Transform3D(Basis.IDENTITY, Vector3(-faz.x, 0, -faz.y)) * kok
	if a.has("detay"):
		var hb := sk.find_bone("Hip")
		var ana: Node3D = null
		for n in g.model.find_children("*", "MeshInstance3D", true, false):
			ana = n if n.skin != null and ana == null else ana
		print("KAPICI yer kisi=", p.global_position, " iskelet=", sk.global_position, " ag=", ana.global_position, " hip dinlenme=", kok * sk.get_bone_global_rest(hb).origin, " hip simdi=", kok * sk.get_bone_global_pose(hb).origin, " olcek=", kok.basis.get_scale(), " donus=", kok.basis.get_euler(), " ag donus=", ana.global_basis.get_euler())
	for poz: Array in [[0.0, 0.0], [1.4, 0.0], [-1.4, 0.0], [0.5, 0.0], [-0.4, 0.0], [0.0, 0.5], [0.35, -0.4], [0.0, 0.0, 0.12], [0.0, 0.0, -0.12],
			[0.0, 0.0, 0.0, 0.06, 0.0], [0.3, 0.2, 0.0, -0.06, 0.0], [0.0, 0.0, 0.0, 0.0, 0.05], [0.0, 0.0, 0.0, 0.0, -0.06],
			[0.0, 0.0, 0.0, 0.0, 0.0, 1.2], [0.0, 0.0, 0.0, 0.02, 0.0, 0.7], [0.0, 0.0, 0.0, -0.02, 0.0, -0.7]]:      # altıncı sayı: iki üst kol öne/arkaya (rad); dört ve beşinci: kalça yana/öne (m), oyunda ölçülen salınım ±5 cm
		var eski := {}
		for nm: String in ["L_Thigh", "R_Thigh", "Waist", "L_Upperarm", "R_Upperarm"]:
			var b := sk.find_bone(nm)
			eski[b] = sk.get_bone_pose_rotation(b)
			var bg := sk.get_bone_global_pose(b)
			var aci: Basis = Basis(Vector3.RIGHT, float(poz[0])) * Basis(Vector3.BACK, float(poz[1]) * (1.0 if nm.begins_with("L") else -1.0))
			if nm == "Waist":
				aci = Basis(Vector3.RIGHT, float(poz[2]) if poz.size() > 2 else 0.0)
			elif nm.ends_with("arm"):
				aci = Basis(Vector3.RIGHT, -float(poz[5]) if poz.size() > 5 else 0.0)
			sk.set_bone_pose_rotation(b, (sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.inverse() * aci * bg.basis).get_rotation_quaternion())
		var hi := sk.find_bone("Hip")
		var hy := sk.get_bone_pose_position(hi)
		if poz.size() > 4:
			var ata := kok * sk.get_bone_global_pose(sk.get_bone_parent(hi)) if sk.get_bone_parent(hi) >= 0 else kok
			sk.set_bone_pose_position(hi, ata.affine_inverse() * (kok * sk.get_bone_global_pose(hi).origin + Vector3(poz[3], 0, poz[4])))
		_poz = str(poz)
		var s := _say(g.model, sk, kok, acik)
		tasan = maxi(tasan, s.x)
		cizilen = maxi(cizilen, s.y)
		sk.set_bone_pose_position(hi, hy)
		for b: int in eski:
			sk.set_bone_pose_rotation(b, eski[b])
	p.queue_free()
	return Vector2i(tasan, cizilen)


## izle=<sn>: kişi kendi halinde (bosta=1 değilse iki eliyle kabın ağzını ve öndeki feneri tutarken) kalçası ve elleri ne kadar geziyor
func _izle(p: Node3D, g: Node, acik: bool) -> void:
	await get_tree().create_timer(1.5).timeout
	var olc := {}
	var en := 0.0
	var son := Time.get_ticks_msec() + int(float(a["izle"]) * 1000.0)
	var kare := 0
	while Time.get_ticks_msec() < son:
		await get_tree().process_frame
		if p.get_node_or_null("KapIci"):
			await get_tree().process_frame
		var sk: Skeleton3D = g.skel
		var kok: Transform3D = p.global_transform.affine_inverse() * sk.global_transform
		kare += 1
		for nm: String in ["Hip", "L_Hand", "R_Hand", "Head"]:
			var q := kok * sk.get_bone_global_pose(sk.find_bone(nm)).origin
			if not olc.has(nm):
				olc[nm] = [q, q]
			olc[nm] = [(olc[nm][0] as Vector3).min(q), (olc[nm][1] as Vector3).max(q)]
			if nm == "Hip":
				en = maxf(en, Vector2(q.x, q.z).length())
	print("KAPICI izle acik=", acik, " kare=", kare, " kalca en uzak=%.3f" % en)
	for nm: String in olc:
		print("KAPICI izle   ", nm, " en az=", (olc[nm][0] as Vector3).snapped(Vector3.ONE * 0.001), " en cok=", (olc[nm][1] as Vector3).snapped(Vector3.ONE * 0.001))


## x: ağzın altında kabın dışına taşan üçgen, y: çizilen üçgen
func _say(model: Node, sk: Skeleton3D, kok: Transform3D, yaz := false) -> Vector2i:
	var r := Vector2i.ZERO
	var dis := float(a["dis"])
	var ust := float(a["agiz"]) - 0.05
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.visible or mi.skin == null or not mi.mesh is ArrayMesh:
			continue
		var tr: Array[Transform3D] = []
		var kol := PackedByteArray()
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(b))
			tr.append(kok * sk.get_bone_global_pose(bi) * mi.skin.get_bind_pose(b) if bi >= 0 else kok)
			var nm := sk.get_bone_name(bi) if bi >= 0 else ""
			kol.append(1 if nm.contains("arm") or nm.contains("Hand") or nm.contains("Thumb") or nm.contains("Index") or nm.contains("Middle") or nm.contains("Ring") or nm.contains("Pinky") else 0)
		for si in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(si)
			if not arr[Mesh.ARRAY_INDEX] is PackedInt32Array or not arr[Mesh.ARRAY_BONES] is PackedInt32Array:
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var bpv: int = bo.size() / maxi(v.size(), 1)
			var d := PackedByteArray()
			d.resize(v.size())
			for k in v.size():
				var q := Vector3.ZERO
				var el := 0.0
				for j in bpv:
					var w := we[k * bpv + j]
					if w > 0.0:
						q += (tr[bo[k * bpv + j]] * v[k]) * w
						el += w * kol[bo[k * bpv + j]]
				d[k] = 1 if el < 0.5 and q.y < ust and q.y > 0.05 and Vector2(q.x, q.z).length() > dis else 0
			if yaz and a.has("detay"):      # taşan köşeler: hangi kemikte, dinlenmede nerede, şimdi nerede
				var say := {}
				for k in v.size():
					if d[k]:
						var en := 0
						for j in bpv:
							en = j if we[k * bpv + j] > we[k * bpv + en] else en
						var bi2 := mi.skin.get_bind_bone(bo[k * bpv + en])
						if bi2 < 0:
							bi2 = sk.find_bone(mi.skin.get_bind_name(bo[k * bpv + en]))
						var nm2 := sk.get_bone_name(bi2)
						if not say.has(nm2):
							say[nm2] = [0, v[k].snapped(Vector3.ONE * 0.001), (tr[bo[k * bpv + en]] * v[k]).snapped(Vector3.ONE * 0.01)]
						say[nm2][0] += 1
				print("KAPICI detay poz ", _poz, " ", mi.name, " ", say)
			if yaz and _ham.get(mi) is ArrayMesh and _ham[mi] != mi.mesh:
				var u := _uzat(v, bo, we, ix, bpv, _ham[mi].surface_get_arrays(si), tr, kol, _ilk_boy.get_or_add([mi, si], PackedFloat32Array()))
				_poz_uzayan.append(u)
				_uzayan = maxi(_uzayan, u)
			for t in range(0, ix.size() - 2, 3):
				r.y += 1
				if d[ix[t]] + d[ix[t + 1]] + d[ix[t + 2]] > 0:
					r.x += 1
	return r


func _uzat(v: PackedVector3Array, bo: PackedInt32Array, we: PackedFloat32Array, ix: PackedInt32Array, bpv: int, h: Array, tr: Array[Transform3D], kol: PackedByteArray, ilk: PackedFloat32Array) -> int:
	var ilk_mi := ilk.is_empty()
	var hv: PackedVector3Array = h[Mesh.ARRAY_VERTEX]
	var hb: PackedInt32Array = h[Mesh.ARRAY_BONES]
	var hw: PackedFloat32Array = h[Mesh.ARRAY_WEIGHTS]
	var q := PackedVector3Array()
	var hq := PackedVector3Array()
	q.resize(v.size())
	hq.resize(v.size())
	var ic := PackedByteArray()
	ic.resize(v.size())
	for k in v.size():
		var x := Vector3.ZERO
		var y := Vector3.ZERO
		var el := 0.0
		for j in bpv:
			var i := k * bpv + j
			if we[i] > 0.0:
				x += (tr[bo[i]] * v[k]) * we[i]
			if hw[i] > 0.0:
				y += (tr[hb[i]] * hv[k]) * hw[i]
				el += hw[i] * kol[hb[i]]
		q[k] = x
		hq[k] = y
		ic[k] = 1 if el < 0.5 and x.y > float(a["agiz"]) - 0.03 and x.y < float(a["agiz"]) + 0.2 else 0
	var n := 0
	for t in range(0, ix.size() - 2, 3):
		if not ilk_mi and ic[ix[t]] + ic[ix[t + 1]] + ic[ix[t + 2]] < 3:
			continue
		var e := 0.0
		var he := 0.0
		for j in 3:
			var b := ix[t + j]
			var c := ix[t + (j + 1) % 3]
			e = maxf(e, q[b].distance_to(q[c]))
			he = maxf(he, hq[b].distance_to(hq[c]))
		if ilk_mi:
			ilk.append(he)
		if ic[ix[t]] + ic[ix[t + 1]] + ic[ix[t + 2]] == 3 and e > 0.05 and e > maxf(he, ilk[t / 3]) * 1.6:
			n += 1
	return n
