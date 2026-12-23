extends Node3D
## KUMAŞ 43 POZ DÖKÜMÜ: kadro modellerini oyunun kendi giydirmesiyle (Person + GDeri) hareket ettirir; her örnek anında her
## deri bağının matrisini (iskelet uzayı: kemik pozu × bağ pozu) ve bir kez de giydirilmiş ağın dizilerini diske yazar.
## Ölçü (olc.py) ve düzeltme (tools/model/kumas43.py) bu dökümden çalışır: poz oyunun kendi pozu, hesap Python'da.
##   godot --headless --fixed-fps 30 --path . res://tests/_kumas43/poz_dok.tscn -- cikti=<klasör> [modeller=urban,fatih | parca=0/4]
##        [hareketler=dur,konus,yuru,...]
## <ad>.json: ağlar (dizi boyları), kemikler, kareler [hareket, sn]; <ad>.bin: float32/int32 diziler (sıra json'da)

const GD := preload("res://scripts/npc/g_deri.gd")
const Esleme := preload("res://scripts/npc/g_deri_esleme.gd")
const SIRA := 8
const ARA := 2.2
## ad, kurulum, yerleşme (sn), örnek aralığı (sn), örnek sayısı
const HAREKET := [
	["dur", 1.0, 0.45, 8],
	["konus", 0.6, 0.3, 8],
	["kalkis", 0.0, 0.0667, 12],     # durmadan yürüyüşe
	["yuru", 0.7, 0.0667, 18],
	["yuru_hizli", 0.7, 0.0667, 14],
	["kos", 0.6, 0.05, 16],
	["durus", 0.05, 0.1, 4],
	["don", 0.1, 0.1333, 8],
	["comel", 0.1, 0.1667, 8],
	["comel_kalk", 0.1, 0.1667, 4],
	["otur", 0.1, 0.1667, 8],
	["otur_konus", 0.5, 0.35, 4],
	["otur_kalk", 0.1, 0.1667, 4],
	["yer", 0.1, 0.1667, 8],
	["yer_kalk", 0.1, 0.1667, 5],
	["egil", 0.1, 0.2, 5],           # selam (bow)
	["tekme", 0.2, 0.1, 9],
	["uzan", 0.2, 0.3, 4],           # lean_down
	["cek_a", 0.2, 0.3, 3],          # thrust_a
	["it", 0.4, 0.3, 3],             # push
	["cekic", 0.4, 0.15, 6],         # hammer
	["kosu_poz", 0.3, 0.2, 9],       # kalabalığın donmuş koşu pozları: run_a, run_m, run_b
	["tirman", 0.3, 0.3, 4],         # climb_a / climb_b
	["bin", 0.6, 0.3, 3],            # ride
]
const IS := {"comel": "crouch", "otur": "sit", "otur_konus": "sit", "yer": "sit_ground", "uzan": "lean_down", "cek_a": "thrust_a",
	"it": "push", "cekic": "hammer", "bin": "ride"}

var _arg := {"cikti": "/tmp/kumas43/poz", "modeller": "", "parca": "0/1", "hareketler": ""}
var _k: Array = []
var _kam: Camera3D


func _ready() -> void:
	GameState.autotest = true
	seed(7)
	for a in OS.get_cmdline_user_args():
		var p := a.split("=", true, 1)
		if p.size() == 2:
			_arg[p[0]] = p[1]
	DirAccess.make_dir_recursive_absolute(_arg["cikti"])
	var zemin := StaticBody3D.new()
	var kb := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(400, 1, 400)
	kb.shape = bx
	zemin.add_child(kb)
	zemin.position.y = -0.5
	add_child(zemin)
	_kam = Camera3D.new()
	add_child(_kam)
	_kam.current = true
	calistir.call_deferred()


func _modeller() -> Array:
	var ms: Array = []
	if str(_arg["modeller"]) != "":
		ms = Array(str(_arg["modeller"]).split(","))
	else:
		ms = Esleme.katalog().keys()
		ms.sort()
		ms = ms.filter(func(m): return ResourceLoader.exists("res://assets/models/g/kadro/%s.glb" % m))
	var pr := str(_arg["parca"]).split("/")
	var o: Array = []
	for i in ms.size():
		if i % int(pr[1]) == int(pr[0]):
			o.append(ms[i])
	return o


func calistir() -> void:
	var ms := _modeller()
	var i := 0
	while i < ms.size():
		await _grup(ms.slice(i, i + SIRA))
		i += SIRA
	print("POZDOK bitti %d model" % ms.size())
	get_tree().quit()


func _bekle(sn: float) -> void:
	var t := 0.0
	while t < sn - 0.001:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		_yurut(dt)


var _hiz := 0.0
var _z := 0.0

func _yurut(dt: float) -> void:
	_z += _hiz * dt
	for e: Dictionary in _k:
		(e["k"] as Node3D).position.z = _z
	_kam.position = Vector3(0, 1.5, _z + 6.0)


func _grup(ms: Array) -> void:
	_k.clear()
	_z = 0.0
	_hiz = 0.0
	for i in ms.size():
		var s := Person.new({"coat": Color("6a5a4a")})
		s.set_meta("gderi_model", ms[i])
		s.set_meta("no_chat", true)
		s.set_meta("no_talk", true)
		add_child(s)
		s.position = Vector3((i - (ms.size() - 1) * 0.5) * ARA, 0, 0)
		_k.append({"ad": ms[i], "k": s, "kare": [], "veri": PackedFloat32Array()})
	_yurut(0.0)
	await _bekle(0.8)
	for e: Dictionary in _k:
		_ag_yaz(e)
	var sec: PackedStringArray = str(_arg["hareketler"]).split(",", false)
	for h: Array in HAREKET:
		if not sec.is_empty() and not str(h[0]) in sec:
			continue
		await _hareket(h)
	for e: Dictionary in _k:
		_bitir(e)
	for e: Dictionary in _k:
		(e["k"] as Node).queue_free()
	await get_tree().process_frame


func _hareket(h: Array) -> void:
	var ad := str(h[0])
	_hiz = {"kalkis": 1.4, "yuru": 1.2, "yuru_hizli": 1.9, "kos": 3.6}.get(ad, 0.0)
	for e: Dictionary in _k:
		var s: Person = e["k"]
		s.talking = ad in ["konus", "otur_konus"]
		s.set_activity(IS.get(ad, ""))
		if ad == "egil":
			s.emote("bow")
		elif ad == "tekme":
			s.kick()
		if not ad in ["don"]:
			s.rotation.y = 0.0
	if ad in ["dur", "it", "cekic", "uzan", "tekme"]:
		await _bekle(0.6)
	await _bekle(float(h[1]))
	for i in int(h[3]):
		for e: Dictionary in _k:
			var s: Person = e["k"]
			if ad == "don" and i % 3 == 0:
				s.rotation.y += deg_to_rad([90.0, -120.0, 60.0][(i / 3) % 3])
			elif ad == "kosu_poz" and i % 3 == 0:
				s.set_activity(["run_a", "run_m", "run_b"][i / 3])
			elif ad == "tirman" and i % 2 == 0:
				s.set_activity(["climb_a", "climb_b"][i / 2])
		await _bekle(float(h[2]))
		for e: Dictionary in _k:
			_ornek(e, ad, i)
		await _kare_bitti(ad, i)
	if _hiz == 0.0 and ad in ["tekme", "egil"]:
		await _bekle(1.6)


## cek.gd burada kare çeker
func _kare_bitti(_ad: String, _i: int) -> void:
	pass


func _aglar(e: Dictionary) -> Array:
	var g = (e["k"] as Node).get_node_or_null("GDeri")
	if g == null or not g.giyili():
		return []
	var o: Array = []
	for c in (g.model as Node3D).find_children("*", "MeshInstance3D", true, false):
		if (c as MeshInstance3D).mesh != null and (c as MeshInstance3D).skin != null:
			o.append(c)
	return o


func _ag_yaz(e: Dictionary) -> void:
	var l := _aglar(e)
	if l.is_empty():
		print("POZDOK model yok ", e["ad"])
		return
	var g = (e["k"] as Node).get_node("GDeri")
	var f := FileAccess.open(str(_arg["cikti"]).path_join(str(e["ad"]) + ".ag"), FileAccess.WRITE)
	var ust: Array = []
	for mi: MeshInstance3D in l:
		for si in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			var cl := PackedFloat32Array()
			if a[Mesh.ARRAY_COLOR] is PackedColorArray:
				for c: Color in a[Mesh.ARRAY_COLOR]:
					cl.append_array([c.r, c.g, c.b, c.a])
			ust.append({"ad": String(mi.name), "v": v.size(), "bpv": bo.size() / v.size(), "ix": ix.size(), "cl": cl.size(), "bag": mi.skin.get_bind_count(),
				"kaynak_v": int((mi.mesh.get_meta("kaynak_len", PackedInt32Array([v.size()])) as PackedInt32Array)[si])})
			f.store_buffer(v.to_byte_array())
			f.store_buffer((a[Mesh.ARRAY_NORMAL] as PackedVector3Array).to_byte_array())
			f.store_buffer(uv.to_byte_array())
			f.store_buffer(cl.to_byte_array())
			f.store_buffer(bo.to_byte_array())
			f.store_buffer(we.to_byte_array())
			f.store_buffer(ix.to_byte_array())
	f.close()
	e["ust"] = ust
	var mi0: MeshInstance3D = l[0]
	var skel: Skeleton3D = g.skel
	var kem: Array = []
	var bag: Array = []
	for b in mi0.skin.get_bind_count():
		var bi := mi0.skin.get_bind_bone(b)
		if bi < 0:
			bi = skel.find_bone(mi0.skin.get_bind_name(b))
		bag.append(bi)
		kem.append(skel.get_bone_name(bi) if bi >= 0 else "")
	e["bag"] = bag
	e["kem"] = kem
	e["skin"] = mi0.skin
	e["skel"] = skel
	e["olcek"] = g.olcek


func _ornek(e: Dictionary, ad: String, i: int) -> void:
	if not e.has("skel") or not is_instance_valid(e["skel"]):
		return
	var skel: Skeleton3D = e["skel"]
	var d: PackedFloat32Array = e["veri"]
	var kok := (e["k"] as Node3D).global_transform.affine_inverse() * skel.global_transform
	_ekle(d, kok)
	var bag: Array = e["bag"]
	for b in bag.size():
		_ekle(d, skel.get_bone_global_pose(maxi(bag[b], 0)) * (e["skin"] as Skin).get_bind_pose(b))
	e["veri"] = d
	(e["kare"] as Array).append([ad, i])


static func _ekle(d: PackedFloat32Array, t: Transform3D) -> void:
	for r in 3:
		d.append(t.basis.x[r])
		d.append(t.basis.y[r])
		d.append(t.basis.z[r])
		d.append(t.origin[r])


func _bitir(e: Dictionary) -> void:
	if not e.has("ust"):
		return
	var yol := str(_arg["cikti"]).path_join(str(e["ad"]))
	var f := FileAccess.open(yol + ".poz", FileAccess.WRITE)
	f.store_buffer((e["veri"] as PackedFloat32Array).to_byte_array())
	f.close()
	var j := FileAccess.open(yol + ".json", FileAccess.WRITE)
	j.store_string(JSON.stringify({"ad": e["ad"], "aglar": e["ust"], "kemik": e["kem"], "kare": e["kare"], "olcek": e["olcek"]}))
	j.close()
	print("POZDOK ", e["ad"], " kare=", (e["kare"] as Array).size())
