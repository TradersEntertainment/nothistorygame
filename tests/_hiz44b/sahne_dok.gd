extends SceneTree
## HIZ A maddeleri: bir bölümün davranış dökümü. Aynı tohum ve sabit kare süresiyle iki ağaç (eski, yeni) koşulur, dosyalar
## karşılaştırılır (tests/_hiz44b/dok_kiyas.py). Ekran kartlı koşu ister (çoklu ağ dönüşümleri başsızda okunmaz):
## sablon_release.exe --path . --fixed-fps 60 --audio-driver Dummy --script res://tests/_hiz44b/sahne_dok.gd -- --chapter=26
## DOK_DOSYA çıktı, DOK_SN oyun süresi (sn), DOK_TOHUM tohum
func _initialize() -> void:
	seed(int(OS.get_environment("DOK_TOHUM")) if OS.has_environment("DOK_TOHUM") else 7)
	var k := Kok.new()
	k.name = "DokKok"
	root.add_child.call_deferred(k)


class Kok extends Node:
	var _f := 0
	var _n := 0
	var _d: FileAccess
	var _son := 1200
	var _mm: Array = []
	var _as: Node

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_priority = 100000
		if OS.has_environment("DOK_SN"):
			_son = int(float(OS.get_environment("DOK_SN")) * 60.0)
		_d = FileAccess.open(OS.get_environment("DOK_DOSYA"), FileAccess.WRITE)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		get_tree().change_scene_to_file.call_deferred("res://scenes/main.tscn")

	func _process(_dt: float) -> void:
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var s := get_tree().current_scene
		if s == null or not s.scene_file_path.get_file().begins_with("chapter") or get_tree().get_nodes_in_group("persons").size() < 8:
			return
		if _f == 0:
			print("DOK basladi sahne=%s kisi=%d" % [s.scene_file_path, get_tree().get_nodes_in_group("persons").size()])
			for m: Node in get_tree().root.find_children("*", "MultiMeshInstance3D", true, false):
				if (m as MultiMeshInstance3D).multimesh != null and (m as MultiMeshInstance3D).multimesh.instance_count <= 2000:
					_mm.append(m)
			for n: Node in get_tree().root.find_children("*", "", true, false):
				if n.get_script() and (n.get_script() as Script).resource_path.ends_with("level/assault.gd"):
					_as = n
		_f += 1
		if _f % 6 == 0:
			_yaz()
		if _f >= _son:
			print("DOK bitti kare=%d kayit=%d" % [_f, _n])
			_d.close()
			get_tree().quit()

	func _satir(ad: String, v) -> void:
		_d.store_line("%d\t%s\t%s" % [_f, ad, var_to_bytes(v).hex_encode() if v is Array or v is PackedFloat32Array else str(v)])

	func _yaz() -> void:
		_n += 1
		var i := 0
		for p: Node in get_tree().get_nodes_in_group("persons"):
			var t := (p as Node3D).global_transform
			_satir("kisi%d" % i, PackedFloat32Array([t.origin.x, t.origin.y, t.origin.z, t.basis.x.x, t.basis.x.z, t.basis.y.y, t.basis.z.x, t.basis.z.y, t.basis.z.z, float((p as Node3D).visible)]))
			i += 1
		if is_instance_valid(_as) and _as.get("_climb") is Array:
			var k := 0
			for c: Dictionary in _as._climb:
				_satir("tirman%d" % k, PackedFloat32Array([c["t"], c.get("a", 1.0), c["fall"]]))
				k += 1
		if _f % 30 == 0:
			var j := 0
			for m in _mm:
				if is_instance_valid(m) and m.is_visible_in_tree():
					var mm: MultiMesh = m.multimesh
					var a := PackedFloat32Array()
					# Gizli (sıfır boylu ya da yerin dibindeki) örnekler sıraya göre değil kümeye göre: sıkı yerleşim (A6) onları atar
					var g := mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
					var ls: Array = []
					for q in g:
						var x := mm.get_instance_transform(q)
						if x.basis.determinant() != 0.0 and x.origin.y > -40.0:
							ls.append("%.5f %.5f %.5f %.5f" % [x.origin.x, x.origin.y, x.origin.z, x.basis.x.length()])
					ls.sort()
					_satir("coklu%d" % j, "|".join(ls).md5_text() + " " + str(ls.size()))
				j += 1
