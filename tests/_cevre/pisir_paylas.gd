extends Node
## SINAMA (görüntüsüz): Props.bake_static aynı ağı kullanan parçaların normal ve boya dizisini bozmaz (28 Aralık: iş parçacıkları ortak diziye yazıyordu).
## Hızlı yol (_pisir_hizli) ile eski yol (_pisir_dizi) aynı işlerden aynı köşe, normal ve rengi vermeli; işlerin kendi dizileri değişmemeli.
const Props := preload("res://scripts/level/props.gd")


func _ozet(d: Array) -> Array:
	return [hash(d[Mesh.ARRAY_VERTEX]), hash(_yuvar(d[Mesh.ARRAY_NORMAL])), (d[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()]


func _yuvar(n: PackedVector3Array) -> PackedVector3Array:
	var o := PackedVector3Array()
	for v in n:
		o.append(v.snapped(Vector3.ONE * 0.01) + Vector3.ZERO)
	return o


func _ready() -> void:
	var kure := SphereMesh.new()
	kure.radial_segments = 48
	kure.rings = 24
	var arr := kure.surface_get_arrays(0)
	arr[Mesh.ARRAY_TANGENT] = null
	var ilk := hash(arr[Mesh.ARRAY_NORMAL])
	var isler: Array = []
	for i in 12:
		isler.append([Transform3D(Basis.from_euler(Vector3(0.3 * i, 0.5 * i, 0.0)).scaled(Vector3(1, 1.0 + i * 0.2, 1)), Vector3(i, 0, 0)), arr, Color(0.5, 0.4, 0.3), false, false])
	var eski := _ozet(Props._pisir_dizi(isler))
	print("PISIR eski yol girdi_bozuldu=%s" % (hash(arr[Mesh.ARRAY_NORMAL]) != ilk))
	var yeni := _ozet(Props._pisir_hizli(isler))
	print("PISIR hizli yol girdi_bozuldu=%s ayni_kose=%s ayni_normal=%s" % [hash(arr[Mesh.ARRAY_NORMAL]) != ilk, eski[0] == yeni[0], eski[1] == yeni[1]])
	var arr2 := kure.surface_get_arrays(0)
	arr2[Mesh.ARRAY_TANGENT] = null
	for i: Array in isler:
		i[1] = arr2
	var fark := 0
	for tur in 40:
		var kutu: Array = []
		kutu.resize(8)
		var g := WorkerThreadPool.add_group_task(func(k: int) -> void: kutu[k] = Props._pisir_hizli(isler), 8, -1, true)
		WorkerThreadPool.wait_for_group_task_completion(g)
		for k in 8:
			if kutu[k] == null or _ozet(kutu[k]) != eski:
				fark += 1
	print("PISIR yan yana 320 koşu, farklı çıkan=%d" % fark)
	print("PISIR %s" % ("GECTI" if fark == 0 and eski == yeni and hash(arr2[Mesh.ARRAY_NORMAL]) == ilk else "KALDI"))
	get_tree().quit()
