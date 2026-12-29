extends "res://tests/_cevre/yuk_olc.gd"
## Hücum sürerken oyuncunun gördüğü kare süresi: yuk_olc.gd'nin YUK_SAF ölçümü; 2. saniyede bölümün hücum anı (varsa) başlatılır.


func _saf(sn: float) -> void:
	_baslat()
	await super._saf(sn)


func _baslat() -> void:
	while GameState._loader != null:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	if OS.has_environment("YUK_KUR"):      # bölümü hücum anına getiren küçük betik: kur(ch, pl) (hucum_say.gd'nin "betik"i)
		var k: Node = load(OS.get_environment("YUK_KUR")).new()
		add_child(k)
		var pl := get_tree().get_first_node_in_group("player")
		print("YUK hücum kuruldu")
		k.kur(pl.get_parent(), pl)
		return
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		var s: Script = n.get_script()
		if s != null and s.resource_path.ends_with("level/hucum_ani.gd"):
			n.basla()
			print("YUK hücum başladı: ", n.durum())
			await get_tree().create_timer(12.0).timeout
			print("YUK hücum sürüyor: ", n.durum())
			return
	print("YUK hücum anı yok (eski hâl)")
