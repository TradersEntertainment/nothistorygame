extends Node
## E41 yer envanteri: geçici tanı sarmalayıcısı (oyun koduna dokunmaz). Oyunu olağan açılıştan (scenes/main.tscn)
## başlatır; E41_SN saniyede bir (ağır çekim/hızlandırma sayılmaz) oyuncunun gözünden tam boy kare alır ve kameranın
## yerini, bakışını, altındaki/önündeki katıyı, kurucu düğümleri ve çizim sayılarını kayit.tsv'ye yazar.
##
## Kare aralarında ana görüntünün çizimi kapalıdır (yazılımla çizimde PACE=1 koşusu ancak böyle biter); kare anında
## E41_ISIN + 1 kare çizilir, sonuncusu kaydedilir (parçacıklar ısınmaz: ateş/duman eksik görünebilir). Kullanım (ayrıntı: kosu.sh):
##   PACE=1 E41_DIR=/root/e41/kare/10a E41_SN=4 xvfb-run ... godot --path . --fixed-fps 20 --rendering-driver opengl3 \
##     --audio-driver Dummy --resolution 1600x900 res://tests/_e41/kosu.tscn -- --chapter=10a --autotest

var _dir := ""
var _sn := 4.0
var _isin := 3
var _t := 0.0          # sahne içi geçen süre (time_scale'den arındırılmış)
var _top := 0.0
var _son := 0.0
var _n := 0
var _kare := 0         # > 0: çizim açık, sayaç bitince kaydedilir
var _f: FileAccess
var _sahne := ""
var _kalici := false
var _say := 0


func _ready() -> void:
	if not _kalici:
		var k: Node = (get_script() as Script).new()
		k.name = "E41Kosu"
		k.set("_kalici", true)
		k.process_mode = Node.PROCESS_MODE_ALWAYS
		k.process_priority = 100000
		get_tree().root.add_child.call_deferred(k)
		get_tree().change_scene_to_file.call_deferred("res://scenes/main.tscn")
		return
	_dir = OS.get_environment("E41_DIR")
	if OS.has_environment("E41_SN"):
		_sn = float(OS.get_environment("E41_SN"))
	if OS.has_environment("E41_ISIN"):
		_isin = int(OS.get_environment("E41_ISIN"))
	DirAccess.make_dir_recursive_absolute(_dir)
	_f = FileAccess.open(_dir.path_join("kayit.tsv"), FileAccess.WRITE)
	_f.store_line("kare\tsahne\tt\ttoplam\tkx\tky\tkz\tbx\tby\tbz\tfov\tkarartma\tcizim\tucgen\tkamera\tyer\ton\tkurucu\treplik")
	_ciz(false)


func _ciz(ac: bool) -> void:
	RenderingServer.viewport_set_update_mode(get_tree().root.get_viewport_rid(),
		RenderingServer.VIEWPORT_UPDATE_ALWAYS if ac else RenderingServer.VIEWPORT_UPDATE_DISABLED)


func _process(dt: float) -> void:
	if not _kalici:
		return
	var sc := get_tree().current_scene
	var ad := sc.scene_file_path.get_file().get_basename() if sc else ""
	if ad != _sahne:
		_sahne = ad
		_t = 0.0
		_son = -_sn + 1.0        # sahne başından 1 sn sonra ilk kare
	if sc == null or ad == "" or ad == "main":
		return
	var g := dt / maxf(Engine.time_scale, 0.0001) if Engine.time_scale > 0.0 else 0.0
	_t += g
	_top += g
	if _kare > 0:
		_kare -= 1
		if _kare == 0:
			_kaydet()
	elif _t - _son >= _sn:
		_son = _t
		if _karartma() > 0.9:
			_satir("-")
			return
		_ciz(true)
		_kare = _isin
		if _isin == 0:       # tek çizim: aynı turun sonunda kaydedilir
			_kaydet()


func _karartma() -> float:
	var h := get_tree().get_first_node_in_group("hud")
	if h and h.get("_fade") != null:
		return (h.get("_fade") as ColorRect).color.a
	return 0.0


func _kaydet() -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img and not img.is_empty():
		_n += 1
		var ad := "t%04d.jpg" % _n
		img.save_jpg(_dir.path_join(ad), 0.88)
		_satir(ad)
	_ciz(false)


func _satir(ad: String) -> void:
	var cam := get_viewport().get_camera_3d()
	var p := Vector3.ZERO
	var b := Vector3.FORWARD
	var fov := 0.0
	var kyol := ""
	var yer := ""
	var on := ""
	if cam:
		p = cam.global_position
		b = -cam.global_basis.z
		fov = cam.fov
		kyol = _yol(cam)
		var ds := cam.get_world_3d().direct_space_state
		if ds:
			yer = _isinla(ds, p, p + Vector3.DOWN * 6.0)
			on = _isinla(ds, p + b * 0.6, p + b * 60.0)
	var h := get_tree().get_first_node_in_group("hud")
	var rep := str(h.get("_shot_key")) if h and h.get("_shot_key") != null else ""
	_f.store_line("\t".join([ad, _sahne, "%.1f" % _t, "%.1f" % _top, "%.2f" % p.x, "%.2f" % p.y, "%.2f" % p.z,
		"%.3f" % b.x, "%.3f" % b.y, "%.3f" % b.z, "%.0f" % fov, "%.2f" % _karartma(),
		str(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)),
		str(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)),
		kyol, yer, on, _kurucular(), rep]))
	_f.flush()


func _isinla(ds: PhysicsDirectSpaceState3D, a: Vector3, c: Vector3) -> String:
	var q := PhysicsRayQueryParameters3D.create(a, c)
	var pl := get_tree().get_first_node_in_group("player")
	if pl is CollisionObject3D:
		q.exclude = [(pl as CollisionObject3D).get_rid()]
	var r := ds.intersect_ray(q)
	if r.is_empty():
		return "-"
	return "%s (%.1f m)" % [_yol(r["collider"]), a.distance_to(r["position"])]


## Düğümün sahne kökünden yolu; numaralı adlar kısaltılır, betikli atalar <dosya> ile işaretlenir
func _yol(n: Node) -> String:
	var p: Array[String] = []
	var sc := get_tree().current_scene
	while n and n != sc and n != get_tree().root:
		var s := str(n.name)
		if s.begins_with("@"):
			s = s.get_slice("@", 1)
		var sk := n.get_script() as Script
		if sk:
			s += "<" + sk.resource_path.get_file().get_basename() + ">"
		p.push_front(s)
		n = n.get_parent()
	if p.size() > 5:
		p = p.slice(0, 5)
	return "/".join(p)


## Sahnedeki görünür kurucu düğümler (scripts/level, scripts/world betikli; ilk üç kat)
func _kurucular() -> String:
	var out := {}
	var sc := get_tree().current_scene
	if sc == null:
		return ""
	var kat: Array = [sc]
	for d in 3:
		var sonra: Array = []
		for n: Node in kat:
			for c in n.get_children():
				if c is Node3D and not (c as Node3D).visible:
					continue
				var sk := c.get_script() as Script
				if sk and (sk.resource_path.begins_with("res://scripts/level/") or sk.resource_path.begins_with("res://scripts/world/")):
					out[sk.resource_path.trim_prefix("res://scripts/").trim_suffix(".gd")] = true
				sonra.append(c)
		kat = sonra
		if kat.size() > 4000:
			break
	return " ".join(out.keys())
