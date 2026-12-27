extends Node3D
## C ekibi ölçüsü: mızrak sapı dokusu (eski/yeni, aynı bayt mı) ve kalkana saplanan ok modelinin kurulma süresi

func _ready() -> void:
	var eb = load("res://tests/_onar/C_eski_blades.gd")
	for tur in 3:
		var t0 := Time.get_ticks_usec()
		var a: ImageTexture = eb._sap_dokusu()
		var t1 := Time.get_ticks_usec()
		var b: ImageTexture = Blades._sap_dokusu()
		var t2 := Time.get_ticks_usec()
		print("SAP eski=%.1f ms yeni=%.1f ms ayni=%s" % [(t1 - t0) / 1000.0, (t2 - t1) / 1000.0,
			str(a.get_image() != null and b.get_image() != null and a.get_image().get_data() == b.get_image().get_data())])
	for k in 5:
		var ok := Node3D.new()
		add_child(ok)
		Props.cyl(ok, 0.008, 0.68, Vector3.ZERO, Color("6a4a2c"))
		var t0 := Time.get_ticks_usec()
		EsyaModel.alet(ok, "esya_ok", 0.0)
		var t1 := Time.get_ticks_usec()
		var c := ok.duplicate() as Node3D
		add_child(c)
		var t2 := Time.get_ticks_usec()
		print("OK alet=%.1f ms duplicate=%.2f ms cocuk=%d/%d" % [(t1 - t0) / 1000.0, (t2 - t1) / 1000.0, ok.find_children("*", "", true, false).size(), c.find_children("*", "", true, false).size()])
	get_tree().quit()
