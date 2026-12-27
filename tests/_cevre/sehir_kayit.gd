extends Node
## Sokak önbelleğini (ist_onbellek/sokak_*.bin) düz JSON'a çevirir: bassiz.sh res://tests/_cevre/sehir_kayit.tscn <girdi.bin> <çıktı.json>
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var f := FileAccess.open_compressed(a[0], FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		print("KAYIT acilmadi ", a)
		get_tree().quit()
		return
	var v: Dictionary = f.get_var(false)
	var d := {}
	for k in v:
		d[str(k)] = _duz(v[k])
		print("KAYIT ", k, " ", type_string(typeof(v[k])), " ", v[k].size() if (v[k] is Array or v[k] is Dictionary or typeof(v[k]) >= TYPE_PACKED_BYTE_ARRAY) else v[k])
	var g := FileAccess.open(a[1], FileAccess.WRITE)
	g.store_string(JSON.stringify(d))
	g.close()
	print("KAYIT yazildi")
	get_tree().quit()


func _duz(v: Variant) -> Variant:
	if v is Vector2:
		return [snappedf(v.x, 0.01), snappedf(v.y, 0.01)]
	if v is Vector3:
		return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]
	if v is PackedByteArray:
		return Marshalls.raw_to_base64(v)
	if v is Dictionary:
		var d := {}
		for k in v:
			d[str(k)] = _duz(v[k])
		return d
	if v is Array or typeof(v) >= TYPE_PACKED_BYTE_ARRAY:
		var l := []
		for e in v:
			l.append(_duz(e))
		return l
	if v is Rect2 or v is Vector2i or v is Color or v is Transform3D or v is Basis:
		return str(v)
	return v
