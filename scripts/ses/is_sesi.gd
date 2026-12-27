extends Node
## İş sesi (EFEKT; ortak parça, her bölümde kendiliğinden çalışır). Ne yapar: kameraya yakın çalışan kişilerin (çekiç, balta, kürek, süpürge,
## testere, kepçe, yontma, alkış) sesini kolun GERÇEK vuruş anında çalar; "tekerli" grubundaki araba yürürken tekerleği takırdar.
## Nasıl kurulur: Audio kendisi ekler; kişi için bir şey yapılmaz, araba için add_to_group("tekerli"). Ayarlar: AYAR, IS, ALET, meta "is_sessiz".

const AYAR := {"yakin": 17.0, "en_cok": 5, "tara": 0.35, "teker_yakin": 30.0}
## iş → [aile, dB, ölçü]; ölçü "vurus": kol kalkıp indiği an · [tempo, evre…]: rig saatinin o evresi (rig.gd ile aynı tempo)
const IS := {
	"hammer": ["cekic", -9.0, "vurus"], "chop": ["dogra", -11.0, "vurus"], "dig": ["kazma", -10.0, [0.45, 0.2]],
	"sweep": ["supurge", -12.0, [0.8276, 0.0, 0.5]], "saw": ["testere", -10.0, [1.337, 0.0]],
	"stir": ["kazan", -14.0, [0.2387, 0.3]], "whittle": ["yont", -13.0, [0.9, 0.35]], "clap": ["el_cirp", -12.0, "alkis"]}
## eldeki alet → aile (iş aynı, alet başka)
const ALET := {"mallet": "tokmak", "axe": "balta", "pickaxe": "kazma", "cleaver": "dogra", "knife": "dogra", "hammer": "cekic", "chisel": "cekic"}
const KALDIR := 0.16          # bundan az inen kol (rad) vuruş sayılmaz

var _t := 0.0
var _isci := []               # [kişi, rig, iş, aile, dB, ölçü, son değer, en kalkık, son değişim]
var _araba := {}              # araba → [çalar, son yer, hız]


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = float(AYAR["tara"])
		_tara()
	for w: Array in _isci:
		_dinle(w, delta)
	_arabalar(delta)


func _tara() -> void:
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		_isci.clear()
		return
	var g := kam.global_position
	var y2 := pow(float(AYAR["yakin"]), 2.0)
	var aday := []
	for grup in ["persons", "soldiers"]:
		for k: Node in get_tree().get_nodes_in_group(grup):
			var r: Variant = k.get("rig")
			if r == null or not IS.has(r.activity):
				continue
			var u := g.distance_squared_to((k as Node3D).global_position)
			if u < y2 and (k as Node3D).is_visible_in_tree() and not k.has_meta("is_sessiz"):
				aday.append([u, k, r])
	aday.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var yeni := []
	for a: Array in aday.slice(0, int(AYAR["en_cok"])):
		var is_ad: String = a[2].activity
		var eski: Array = []
		for w: Array in _isci:
			if is_instance_valid(w[0]) and w[0] == a[1] and w[2] == is_ad:
				eski = w
		if eski.is_empty():
			var b: Array = IS[is_ad]
			eski = [a[1], a[2], is_ad, _aile(a[1], a[2], b[0]) if b[2] is String else b[0], b[1], b[2], NAN, 0.0, 0.0]
		yeni.append(eski)
	_isci = yeni


func _aile(kisi: Node, r: Variant, varsayilan: String) -> String:
	var kap: Array = kisi.get_children()
	for e: Variant in [r.elbow_r, r.elbow_l]:
		if is_instance_valid(e):
			kap.append_array((e as Node).get_children())
	for c: Node in kap:
		if c.has_meta("tool_kind") and ALET.has(c.get_meta("tool_kind")):
			return ALET[c.get_meta("tool_kind")]
	return varsayilan


func _dinle(w: Array, _delta: float) -> void:
	if not is_instance_valid(w[0]) or not is_instance_valid(w[1]) or w[1].activity != w[2]:
		return
	var r: Variant = w[1]
	var cal := false
	var son: float = w[6]
	if w[5] is Array:
		var o: Array = w[5]
		var ph := fposmod(float(r._t) * float(o[0]), 1.0)
		if not is_nan(son) and ph != son:
			for i in range(1, o.size()):
				var e := float(o[i])
				cal = cal or (son < e and ph >= e) or (ph < son and (e <= ph or e > son))
		w[6] = ph
	else:
		if not is_instance_valid(r.arm_r):
			return
		var x: float = r.arm_r.rotation.x if w[5] == "vurus" else -absf(r.arm_r.global_position.distance_to(r.arm_l.global_position) - _el_ara(r))
		if is_nan(son):
			w[6] = x
			w[7] = x
			return
		var d := x - son
		w[7] = minf(float(w[7]), x)
		if float(w[8]) > 0.004 and d <= 0.004 and x - float(w[7]) > (KALDIR if w[5] == "vurus" else 0.05):
			cal = true
			w[7] = x
		w[6] = x
		w[8] = d
	if cal:
		Audio.sfx_at(w[3], w[0], float(w[4]) + randf_range(-1.5, 1.0))


## Alkışta iki elin arası (m)
func _el_ara(r: Variant) -> float:
	if not is_instance_valid(r.elbow_r) or not is_instance_valid(r.elbow_l):
		return 0.0
	var el := Vector3(0, -0.27, 0.01)
	return (r.elbow_r as Node3D).to_global(el).distance_to((r.elbow_l as Node3D).to_global(el)) * 2.0


func _arabalar(delta: float) -> void:
	var kam := get_viewport().get_camera_3d()
	for a: Node in get_tree().get_nodes_in_group("tekerli"):
		if not _araba.has(a):
			_araba[a] = [null, (a as Node3D).global_position, 0.0]
			a.tree_exiting.connect(func() -> void: _araba.erase(a), CONNECT_ONE_SHOT)
			continue
		var d: Array = _araba[a]
		var y := (a as Node3D).global_position
		var v := (d[1] as Vector3).distance_to(y) / maxf(delta, 0.001)
		d[1] = y
		d[2] = lerpf(float(d[2]), minf(v, 6.0) if v < 20.0 else 0.0, clampf(delta * 5.0, 0.0, 1.0))      # sıçrayarak yer değiştirme yürüyüş değil
		var yakin := kam != null and kam.global_position.distance_to(y) < float(AYAR["teker_yakin"])
		if float(d[2]) > 0.12 and yakin and not is_instance_valid(d[0]):
			d[0] = Audio.loop_at("teker", a, -40.0)
		if is_instance_valid(d[0]):
			var p: AudioStreamPlayer3D = d[0]
			p.volume_db = move_toward(p.volume_db, clampf(-16.0 + 5.0 * float(d[2]), -16.0, -4.0) if float(d[2]) > 0.12 else -40.0, delta * 60.0)
			p.pitch_scale = clampf(0.82 + 0.12 * float(d[2]), 0.82, 1.2)
			if p.volume_db < -39.0 and float(d[2]) < 0.05:
				p.queue_free()
				d[0] = null


## Silah kuşanma ve bırakma sesi. Sahne kurulurken kuşanan (doğduğu an) ve kameradan uzaktaki ses çıkarmaz
static func kusan(kisi: Node3D, ne: String, birak := false) -> void:
	if not kisi.is_inside_tree() or Engine.get_process_frames() - int(kisi.get_meta("dogum_kare", Engine.get_process_frames())) < 45:
		return
	var a := ne.to_lower()
	if a.contains("sword") or a.contains("kilic") or a.contains("kilij"):
		Audio.sfx_at("kilic_kin" if birak else "kilic_cek", kisi, -8.0)
	elif a.contains("shield") or a.contains("spear"):
		Audio.sfx_at("zirh", kisi, -13.0)
	elif not birak:
		Audio.sfx_at("al", kisi, -13.0)
