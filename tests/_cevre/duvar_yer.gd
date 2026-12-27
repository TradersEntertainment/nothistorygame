extends Node3D
## Bölüm 25 sur yolu: mazgal açıklıkları, gedik ucu ve fıçı siperinin kapladığı yer (görünmeden ölçü)
func _ready() -> void:
	var sur := SurSet.sec("25", false)
	print("YER eski=%s bosluk=%.2f yol_y=%.2f ic_z=%.2f on_z=%.2f z0=%.2f z1=%.2f" % [sur.eski_mi, sur.gedik_bosluk(), sur.dis_yol_y(), sur.dis_yol_ic_z(), sur.dis_yol_on_z(), sur.dis_sur_z0(), sur.dis_sur_z1()])
	var s := "YER mazgal"
	for i in 14:
		s += " %.2f" % sur.mazgal_x(-3.0 - i)
	print(s)
	print("YER nobetci %.2f oyuncu %.2f" % [sur.mazgal_x(-7.4), sur.mazgal_x(-9.2)])
	var sx := -(sur.gedik_bosluk() + 0.15)
	var k: Node3D = load("res://scripts/level/fici_siper.gd").kur(self, Vector3(sx, 0, sur.dis_sur_z0() + 0.45), Vector3(sx, 0, sur.dis_sur_z1() - 0.45), {"tohum": 25})
	for n in k.find_children("*", "VisualInstance3D", true, false):
		var b: AABB = (n as VisualInstance3D).global_transform * (n as VisualInstance3D).get_aabb()
		print("YER parca %s %s" % [b.position.snapped(Vector3.ONE * 0.01), b.end.snapped(Vector3.ONE * 0.01)])
	get_tree().quit()
