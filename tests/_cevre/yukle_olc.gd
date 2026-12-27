extends Node
## Yükleme ve kare ölçümü (arac/yukle_olc.sh): asıl açılışı (main.tscn) koşar, yanında durur ve sayar.
## Çıktı: YUKLEOLC acilis_ms (motorun başından ana sahneye) yukleme_ms (sahne kurulumu + ilk kare) kare_ms (saniye saniye ortanca) en_uzun_ms

var _t0 := 0
var _sahne := ""
var _hazir := 0
var _son := 0
var _dilim: Array = []
var _kare: Array[float] = []
var _enuzun := 0.0
var _sn := 60.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--yuklesn="):
			_sn = float(a.get_slice("=", 1))
	_t0 = Time.get_ticks_msec()
	print("YUKLEOLC acilis_ms=%d" % _t0)
	var kok := get_tree().root
	(func() -> void:
		get_parent().remove_child(self)
		kok.add_child(self)
		get_tree().current_scene = null
		var b := (load("res://scenes/main.tscn") as PackedScene).instantiate()
		kok.add_child(b)
		get_tree().current_scene = b).call_deferred()


func _process(_d: float) -> void:
	var s := get_tree().current_scene
	var now := Time.get_ticks_usec()
	if s == null or not s.scene_file_path.contains("chapter"):
		return
	if _hazir == 0:
		_hazir = now
		print("YUKLEOLC yukleme_ms=%d sahne=%s" % [Time.get_ticks_msec() - _t0, s.scene_file_path.get_file()])
		_son = now
		return
	var ms := (now - _son) / 1000.0
	_son = now
	_kare.append(ms)
	_enuzun = maxf(_enuzun, ms)
	var top := 0.0
	for k in _kare:
		top += k
	if top >= 5000.0:
		_kare.sort()
		_dilim.append("%.0f" % _kare[_kare.size() / 2])
		_kare.clear()
	if (now - _hazir) / 1e6 >= _sn:
		print("YUKLEOLC kare_ms(5 sn dilim ortancaları)=%s en_uzun_ms=%.0f dugum=%d cizim=%d" % [" ".join(_dilim), _enuzun,
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		var g := get_viewport().get_texture().get_image()
		if g and OS.has_environment("YUKLE_KARE"):
			g.save_jpg(OS.get_environment("YUKLE_KARE"), 0.88)
		get_tree().quit()
