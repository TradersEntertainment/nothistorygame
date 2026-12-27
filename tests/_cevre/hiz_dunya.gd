extends Node3D
## Bir bölgenin dünyasını tek başına kurar ve süreleri yazar (bölüm, kişiler ve görüntü olmadan): kurucuları hızlandırırken kuyruk beklemeden ölçü.
## Koşu: BOLGE=blachernae WORLD_PROF=1 N=400 bash arac/bassiz.sh res://tests/_cevre/hiz_dunya.tscn
const ALAN := {
	"blachernae": [Rect2(-75.0, -62.0, 150.0, 130.0)],
	"byz_walls": [Rect2(-46.0, -48.0, 84.0, 70.0)],
	"byz_aya": [Rect2(-46.0, -114.0, 64.0, 76.0)],
	"galata": [Rect2(-46.0, -72.0, 92.0, 73.2)],
	"horn_chain": [Rect2(-60.0, -8.0, 140.0, 50.0)],
}


## Yüklemeden sonra oyuncu yaklaşınca kurulan tezgâhlar: ana iş parçacığının payı (her biri ayrı karede)
func _tezgah_olc() -> void:
	const AgIs := preload("res://scripts/level/ag_is.gd")
	for s in get_tree().get_nodes_in_group("sonra_kur"):
		var l: Array = []
		for i: Array in s.isler.slice(0, 24):
			var t := Time.get_ticks_usec()
			AgIs.arkada(s._kur.bind(i))
			var a := (Time.get_ticks_usec() - t) / 1000.0
			OS.delay_msec(60)
			var kn := 0.0
			while not AgIs._sonra.is_empty():
				t = Time.get_ticks_usec()
				AgIs._kare()
				kn = maxf(kn, (Time.get_ticks_usec() - t) / 1000.0)
			l.append([snappedf(a, 0.1), snappedf(kn, 0.1)])
		s.isler = s.isler.slice(24)
		print("HIZDUNYA tezgah bekleyen=%d [kurma ms, en uzun yerine koyma ms]: %s" % [s.isler.size(), l])


func _ready() -> void:
	SiegeField.world_on = true
	IstBaglama.acik = false
	OS.set_environment("ESKISUR_PROF", "1")
	var b := OS.get_environment("BOLGE")
	if b == "":
		b = "blachernae"
	for tur in 1:
		var t := Time.get_ticks_msec()
		var f := World1453.build(self, b, ALAN[b], b != "galata")
		print("HIZDUNYA %s kurulum_ms=%d dugum=%d" % [b, Time.get_ticks_msec() - t, get_tree().get_node_count()])
		_tezgah_olc()
		if OS.get_environment("DUNYA_OZET") != "":
			for n in get_tree().get_nodes_in_group("sonra_kur"):
				n.call("bitir")
			for n in f.find_children("*", "", true, false):
				if n.has_method("bitir") and n.get_script() != null and (n.name.contains("Akis") or n.name.contains("YakinKur")):
					n.call("bitir")
			var o: Node = load("res://tests/_cevre/dunya_ozet.gd").new()
			o._f = FileAccess.open(OS.get_environment("DUNYA_OZET"), FileAccess.WRITE)
			o._gez(self, Transform3D.IDENTITY, "")
			o._f.close()
			print("HIZDUNYA ozet satir=%d" % o._n)
			o.free()
	get_tree().quit()
