extends Node3D
## SINAV: teslim klasörü tek başına, tarayıcıda çalışıyor mu? Oyunun kameralarından kare + süre + çizim. ?dilim=2 (gölge dilimi) ?golge=0 ?kare=0 ?sinir=…
const S := preload("res://pismis/set_oku.gd")
var _dt := PackedFloat32Array()
var _say := false

func _process(_d: float) -> void:
	if _say:
		_dt.append(Time.get_ticks_usec() / 1000.0)

func _ek(ad: String, v: String) -> String:
	if not OS.has_feature("web"):
		return v
	var r = JavaScriptBridge.eval("new URLSearchParams(location.search).get('%s')" % ad, true)
	return v if r == null else str(r)

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	var s = S.new(self, "gunduz")
	s.golge_dilim = int(_ek("dilim", "4"))
	s.hal("gunduz")
	s.gunes.shadow_enabled = _ek("golge", "1") == "1"
	s.koy(["sur", "ova", "batarya", "ordugah", "ordu", "halka"])
	s.asama("gedik", 0)
	s.siperlik(1.0)
	print("OLC yukleme ", Time.get_ticks_msec() - t0, " ms")
	for q: Array in [["urban", Vector3(6.6, -3.5, 136.5), 0.6], ["yamak1", Vector3(11.2, -3.5, 135.2), -0.5], ["yamak2", Vector3(12.6, -3.5, 131.5), 1.2]]:
		var n: Node3D = load("res://pismis/%s.scn" % q[0]).instantiate()
		add_child(n)
		n.position = q[1]
		n.rotation.y = q[2]
		n.oyna({"urban": "talk", "yamak1": "ram", "yamak2": "idle"}[q[0]])
	var kj: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://kamera.json"))
	var k := Camera3D.new()
	k.far = 3000.0
	add_child(k)
	k.current = true
	for ad: String in ["arka", "nisan", "yan_sol", "geriye", "ova", "gulle", "a3_gulle", "gece_dolgu", "gece_tepe_ic"]:
		var x: Array = kj[ad]["xf"]
		k.global_transform = Transform3D(Vector3(x[0], x[1], x[2]), Vector3(x[3], x[4], x[5]), Vector3(x[6], x[7], x[8]), Vector3(x[9], x[10], x[11]))
		k.fov = kj[ad]["fov"]
		if ad == "a3_gulle":
			s.asama("gedik", 3)
			s.zemin("gedik")
		if ad == "gece_dolgu":
			s.hal("gece")
			s.kaldir("halka")
			s.koy(["gece", "halka_gece"])
		var t1 := Time.get_ticks_usec()
		await get_tree().process_frame
		await get_tree().process_frame
		var ilk := (Time.get_ticks_usec() - t1) / 1000.0
		for i in 40:
			await get_tree().process_frame
		_dt.clear()
		_say = true
		await get_tree().create_timer(2.0).timeout
		_say = false
		var d := []
		for i in range(1, _dt.size()):
			d.append(_dt[i] - _dt[i - 1])
		d.sort()
		var say := d.size()
		print("OLC %s ilk=%.0fms ortanca=%.2fms kotu5=%.2fms enuzun=%.1fms kare=%d cizim=%d ucgen=%d" % [ad, ilk, d[say / 2], d[int(say * 0.95)], d[-1], say,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		if _ek("kare", "0") == "1":
			await KareGonder.cek(self, ad)
	print("OLC BITTI")
