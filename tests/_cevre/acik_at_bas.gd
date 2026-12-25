extends Node3D
## Binek atların başı: adım, tırıs, dörtnal ve dönüşte başın gövdeye göre açısı zamanla birikiyor mu (görüntüsüz)
##   SURE=240 N=30 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/acik_at_bas.tscn
## Satır: "BAS <tür> <hız> tamam|HATA enbuyuk=<derece>"; sınır 60°


func _ready() -> void:
	for ad: String in ["at", "at_sultan", "at_yuk", "katir", "esek"]:
		for v: float in [1.6, 3.9, 8.6]:
			for yan: float in [0.0, 0.3]:
				var h := Horse.new(Color("6a4a3a"), Color("b3262d"), ad)
				add_child(h)
				h.set_process(false)
				var hm: HayvanModel = h._hm
				if hm == null:
					print("BAS %s model yok" % ad)
					h.queue_free()
					continue
				hm.set_process(false)
				var b: int = (hm.O["bas"] as Array)[-1]
				hm.hiz = 0.0
				hm._process(1.0 / 60.0)
				var q0 := HayvanModel.kemik_kuresel(hm.skel, b).basis.get_rotation_quaternion()
				var en := 0.0
				for f in 600:
					h.position.z += v / 60.0
					hm.hiz = v
					hm.bas_yaw = yan
					hm._process(1.0 / 60.0)
					en = maxf(en, rad_to_deg(q0.angle_to(HayvanModel.kemik_kuresel(hm.skel, b).basis.get_rotation_quaternion())))
				print("BAS %s v=%.1f yan=%.1f %s enbuyuk=%.0f" % [ad, v, yan, "tamam" if en < 60.0 else "HATA", en])
				h.queue_free()
	print("BAS bitti")
	get_tree().quit()
