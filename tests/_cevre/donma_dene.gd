extends Node
## donma_dene.tscn: ana iş 4 saniye bekletilir; 2 saniyelik eşikle DONDU ve COZULDU satırları user://donma.txt'ye düşmeli
func _ready() -> void:
	var d: Node = load("res://scripts/level/donma_gunlugu.gd").new()
	d.esik = 4
	add_child(d)
	DirAccess.remove_absolute("user://donma.txt")
	(d.get_script() as GDScript).set("son_is", "deneme_isi")
	for i in 40:
		await get_tree().process_frame
	OS.delay_msec(4000)
	for i in 5:
		await get_tree().process_frame
	await get_tree().create_timer(1.2).timeout
	var s := FileAccess.get_file_as_string("user://donma.txt")
	print(s)
	print("DONMA_DENE ", "PASS" if "DONDU" in s and "COZULDU" in s and "deneme_isi" in s else "FAIL")
	get_tree().quit()
