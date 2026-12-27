extends "res://tests/_cevre/durus_kare.gd"
## KADRO DÖKÜMÜ (ekransız): kişinin oyunda çizilen son ağı ve birkaç duruştaki (durma, yürüme, koşma, oturma) kemik pozu → <out>/<ad>.*.bin, kemik.json, poz.json + poz.bin
## (poz.bin: duruş × bağ × 3x4 float32, kişinin kökünde). Kumaş, astar ve derinlik payı işini oyunu açmadan denemek için: C:/oyun/arac/kadro/pay_benzet.py, astar_sec.py.
## bash C:/oyun/arac/bassiz.sh res://tests/_cevre/kadro_dok.tscn --out=<klasör> --kim=a,b|hepsi [--dilim=0/3]   (var olan ad atlanır; GDERI_ASTAR0=1 GDERI_AG0=1: astar boyasız ağ)
const GRUP := 8
## ad, hız (m/sn), yerleşme (sn), örnek aralığı (sn), örnek sayısı, etkinlik
var pozsuz := false      # --pozsuz=1: yalnız ağ ve tek duruş (çabuk)
const HAREKET := [["dur", 0.0, 1.0, 0.7, 3, ""], ["yuru", 1.25, 0.8, 0.14, 8, ""], ["kos", 3.4, 0.6, 0.1, 6, ""], ["otur", 0.0, 1.6, 0.1, 1, "sit"], ["yer", 0.0, 1.6, 0.1, 1, "sit_ground"]]
var _k: Array[Node3D] = []
var _z := 0.0

func _bekle(sn: float, hiz: float) -> void:
	var t := 0.0
	while t < sn:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		_z += hiz * dt
		for p in _k:
			p.position.z = _z
		cam.look_at_from_position(Vector3(0, 1.5, _z + 5.0), Vector3(0, 1.0, _z))


func _ready() -> void:
	var dilim := "0/1"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--kim="): kim = a.substr(6).split(",")
		elif a.begins_with("--dilim="): dilim = a.substr(8)
		elif a == "--pozsuz=1": pozsuz = true
	GameState.autotest = true
	seed(7)
	DirAccess.make_dir_recursive_absolute(out)
	if kim == PackedStringArray(["hepsi"]):
		kim = []
		for f in DirAccess.get_files_at("res://assets/models/g/kadro"):
			var ad := f.get_slice(".", 0)
			if f.ends_with(".glb.import") and not (ad.begins_with("fatih") or ad.begins_with("tolga") or ad.begins_with("nihat")):
				kim.append(ad)
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	var l := PackedStringArray()
	for k in range(dilim.get_slice("/", 0).to_int(), kim.size(), dilim.get_slice("/", 1).to_int()):
		if not FileAccess.file_exists(out.path_join(kim[k] + ".poz.json")):
			l.append(kim[k])
	for g in range(0, l.size(), GRUP):
		await _grup(l.slice(g, g + GRUP))
	print("KADRODOK BITTI ", l.size())
	OS.kill(OS.get_process_id())


func _grup(l: PackedStringArray) -> void:
	_z = 0.0
	for i in l.size():
		var p := Person.new({"coat": Color("7a5a3a"), "hat": "none", "mustache": false, "seed": 3})
		p.set_meta("gderi_model", l[i])
		p.set_meta("no_chat", true)
		p.set_meta("no_talk", true)
		add_child(p)
		p.position.x = (i - (l.size() - 1) * 0.5) * 1.6
		_k.append(p)
	for t in 200:
		await _bekle(0.05, 0.0)
		if _k.all(func(p: Node3D) -> bool: return p.get_node_or_null("GDeri") != null and p.get_node("GDeri").skel != null):
			break
	var poz: Array = []
	var bin: Array = []
	for i in l.size():
		poz.append([])
		bin.append([])
	for h: Array in ([["dur", 0.0, 0.1, 0.1, 1, ""]] if pozsuz else HAREKET):
		for p in _k:
			p.call("set_activity", h[5])
		await _bekle(h[2], h[1])
		for s in int(h[4]):
			await _bekle(h[3], h[1])
			for i in l.size():
				var y := "%s/%s.kemik.json" % [out, l[i]]
				_dok(_k[i], l[i])
				if not FileAccess.file_exists(y):
					continue
				for b: Array in JSON.parse_string(FileAccess.get_file_as_string(y)):
					(bin[i] as Array).append_array(b[1])
				(poz[i] as Array).append(str(h[0]) + str(s))
	for i in l.size():
		if (poz[i] as Array).is_empty():
			print("KADRODOK modelsiz ", l[i])
			continue
		FileAccess.open("%s/%s.poz.bin" % [out, l[i]], FileAccess.WRITE).store_buffer(PackedFloat32Array(bin[i]).to_byte_array())
		FileAccess.open("%s/%s.poz.json" % [out, l[i]], FileAccess.WRITE).store_string(JSON.stringify(poz[i]))
	for p in _k:
		p.queue_free()
	_k.clear()
	await get_tree().process_frame
