extends Node
## Kurulu kayıtlarda (level/kurulu_kayit.gd) örnek dönüşümleri boş kalmış çoklu ağ var mı: KLASOR=<yol> bassiz.sh res://tests/_cevre/kayit_mm.tscn
## Görüntüsüz motor MultiMesh dönüşümünü saklamaz: orada yazılan kayıt, oyunda görünmeyen parça bırakır.
func _ready() -> void:
	var d := OS.get_environment("KLASOR")
	var say := [0, 0, 0]
	for f in DirAccess.get_files_at(d):
		if not f.ends_with(".bin"):
			continue
		var fa := FileAccess.open_compressed(d + "/" + f, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		var v: Variant = fa.get_var(false) if fa else null
		if not v is Dictionary:
			continue
		say[0] += 1
		var bos := 0
		for e: Array in (v as Dictionary).get("k", []):
			if e[0] == "oz" and e[1] == "MultiMesh":
				say[1] += 1
				var oz: Dictionary = e[2]
				var n := int((oz.get("instance_count", [0]) as Array)[0])
				var b: PackedFloat32Array = (oz.get("buffer", [PackedFloat32Array()]) as Array)[0]
				if n > 0 and (b.is_empty() or b.count(0.0) == b.size()):
					bos += 1
		if bos > 0:
			say[2] += 1
			print("KAYITMM bos %d %s" % [bos, f])
	print("KAYITMM kayit=%d coklu_ag=%d bos_kayit=%d" % say)
	get_tree().quit()
