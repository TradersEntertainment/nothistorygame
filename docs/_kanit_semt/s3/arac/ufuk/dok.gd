extends SceneTree
## Arazi dökümü (uret.py girdisi): 100 m gerçek ızgara, e −13400…13400, n 12400…−10400, gerçek metre.
##   godot --headless --path . -s docs/_kanit_semt/s3/arac/ufuk/dok.gd -- ARAZI100.bin
func _init() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	for j in 229:
		for i in 269:
			f.store_float(IstGeo.h_ham((-13400.0 + i * 100.0) * IstGeo.S, -(12400.0 - j * 100.0) * IstGeo.S) / IstGeo.S)
	f.close()
	quit()
