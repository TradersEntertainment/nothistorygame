extends Node
## Kap içindeki kişinin oyundaki pozlarını görünmeden döker (gövde sağa sola döner, eller tuttuğu yerde): ağız kırpması çevrimdışı çizilip denensin.
## bash C:/oyun/arac/bassiz.sh res://tests/_cevre/kap_poz_dok.tscn cikti=D:/klasor [spk=SPK_DIOGENES kostum=dio] [acilar=0,60,120,-60,-120] [tut=0: elleri boşta] [model=galileo: kostümsüz, elle kurulan parça]
## cikti/<ad>_ham.bin (parçasız ağ) ve <ad>_kirp.bin (KapIci uygulanmış), aynı pozlarla: köşe/üçgen/kemik sayıları, kaynak ağ, bağların dinlenme ve poz dönüşümleri (kişinin kökünden, m). Çizen: arac/kadro/kap_ciz.py
var a := {"cikti": "", "spk": "SPK_DIOGENES", "kostum": "dio", "model": "", "tut": "1", "acilar": "0,60,120,-60,-120"}


func _ready() -> void:
	for s in OS.get_cmdline_user_args():
		var q := s.split("=", true, 1)
		if q.size() == 2:
			a[q[0]] = q[1]
	var p := Person.new({})
	p.set_meta("gderi_model" if a["model"] != "" else "spk", a["model"] if a["model"] != "" else a["spk"])
	p.set_meta("no_talk", true)
	add_child(p)
	var st: Node = (load("res://scripts/level/bureau.gd") as GDScript).get_script_constant_map()["SeatTwist"].new()
	p.add_child(st)
	if a["model"] == "":
		FigCostume.dress(a["kostum"], p)
	else:
		preload("res://scripts/npc/kap_ici.gd").kur(p, {"kesim": 0.80, "agiz": 0.99, "yaricap": 0.27})
	if a["tut"] == "1":
		Stage.grip_hold(p, p, [Vector3(0.27, 1.36, 0.36), Vector3(-0.27, 1.0, 0.255)], -1.0, 0.0, {"eksenler": [Vector3(1, 0, 0.2), Vector3(0.68, 0, 0.73)], "r": 0.012})
	for t in 400:
		await get_tree().process_frame
		if p.get_node_or_null("GDeri") and p.get_node("GDeri").skel:
			break
	var g: Node = p.get_node_or_null("GDeri")
	if g == null:
		print("KAPPOZ model kurulmadi")
		OS.kill(OS.get_process_id())
		return
	await get_tree().create_timer(0.3).timeout
	var sk: Skeleton3D = g.skel
	var en: MeshInstance3D = null
	for n in g.model.find_children("*", "MeshInstance3D", true, false):
		if n.skin and n.mesh is ArrayMesh and (en == null or n.mesh.surface_get_array_len(0) > en.mesh.surface_get_array_len(0)):
			en = n
	var ham: Mesh = en.mesh
	var parca: Node = p.get_node("KapIci")
	var iz := PackedStringArray()      # sn:kalçanın x,z yeri (parça bağlanana dek)
	for t in 200:
		if parca.get("kirpilan") > 0:
			break
		var hp := p.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Pelvis")).origin
		iz.append("%.2f:%.2f,%.2f" % [t * 0.1 + 0.3, hp.x, hp.z])
		ham = en.mesh      # model kurulduktan sonra ağını değiştirebilir: parçadan hemen önceki
		await get_tree().create_timer(0.1).timeout
	var kirp_poz := PackedFloat32Array()      # parçanın bağladığı andaki duruş (ilk poz olarak yazılır)
	_yaz(kirp_poz, p, sk, en, false)
	var hedef := Node3D.new()
	add_child(hedef)
	var din := PackedFloat32Array()
	var poz := kirp_poz.duplicate()
	var acilar := str(a["acilar"]).split(",")
	_yaz(din, p, sk, en, true)
	for ac in acilar:
		hedef.global_position = p.global_transform * (Basis(Vector3.UP, deg_to_rad(float(ac))) * Vector3(0, 1.6, 2.0))
		st.set("target", hedef if float(ac) != 0.0 else null)
		p.talking = float(ac) != 0.0
		await get_tree().create_timer(2.0).timeout
		await get_tree().process_frame
		_yaz(poz, p, sk, en, false)
	var adlar := []
	for b in en.skin.get_bind_count():
		adlar.append(sk.get_bone_name(_kemik(en, sk, b)))
	var ad: String = a["model"] if a["model"] != "" else a["kostum"]
	for cift: Array in [["_ham", ham], ["_kirp", en.mesh]]:
		var arr: Array = (cift[1] as Mesh).surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var f := FileAccess.open(str(a["cikti"]).path_join(ad + str(cift[0]) + ".bin"), FileAccess.WRITE)
		for s: int in [v.size(), arr[Mesh.ARRAY_INDEX].size(), bo.size() / v.size(), adlar.size(), acilar.size() + 1]:
			f.store_32(s)
		f.store_buffer(v.to_byte_array())
		f.store_buffer((arr[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array())
		f.store_buffer(bo.to_byte_array())
		f.store_buffer((arr[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).to_byte_array())
		f.store_buffer(din.to_byte_array())
		f.store_buffer(poz.to_byte_array())
		f.store_line(JSON.stringify([adlar, ["kirpma ani"] + Array(acilar)]))
		f.close()
	print("KAPPOZ kalca ", " ".join(iz))
	print("KAPPOZ bitti kirpilan=", parca.get("kirpilan"), " kose=", ham.surface_get_array_len(0), "/", en.mesh.surface_get_array_len(0), " poz=", acilar.size() + 1, " burulma=", st.get("_torso"))
	OS.kill(OS.get_process_id())


func _kemik(mi: MeshInstance3D, sk: Skeleton3D, b: int) -> int:
	var bi := mi.skin.get_bind_bone(b)
	return bi if bi >= 0 else sk.find_bone(mi.skin.get_bind_name(b))


func _yaz(c: PackedFloat32Array, p: Node3D, sk: Skeleton3D, mi: MeshInstance3D, dinlenme: bool) -> void:
	var kok := p.global_transform.affine_inverse() * sk.global_transform
	for b in mi.skin.get_bind_count():
		var bi := _kemik(mi, sk, b)
		var t := kok * (sk.get_bone_global_rest(bi) if dinlenme else sk.get_bone_global_pose(bi)) * mi.skin.get_bind_pose(b)
		c.append_array(PackedFloat32Array([t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]))
