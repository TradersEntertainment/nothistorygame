extends Node3D
## acik_at.tscn'nin açıcısı: hafiftir, açılış süresini günlüğe yazar, sonra denemeyi (acik_at.gd) yükler


func _ready() -> void:
	_yaz("AT sahne acildi")
	var b := load("res://tests/_cevre/acik_at.gd") as GDScript
	_yaz("AT deneme yuklendi: %s" % (b != null and b.can_instantiate()))
	if b == null or not b.can_instantiate():
		get_tree().quit()
		return
	add_child(b.new())


func _yaz(t: String) -> void:
	print(t)
	var yol := OS.get_environment("AT_LOG")
	if yol != "":
		var f := FileAccess.open(yol, FileAccess.WRITE_READ if not FileAccess.file_exists(yol) else FileAccess.READ_WRITE)
		f.seek_end()
		f.store_line("%6.1f %s" % [Time.get_ticks_msec() / 1000.0, t])
		f.close()
