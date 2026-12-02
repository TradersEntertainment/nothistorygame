extends Node3D
## G28 başarım: eşya değişim anının en uzun kare süresi (select_item sonrası 0,6 sn), modellerin ilk yükleme süresi
## (EsyaModel.yukleme_us), elde ve çantada üçgen sayısı. Başsız da koşar (kare süresi CPU tarafı).
##   GDERI=0|1 godot --headless --path . res://tests/_tolga28/olcum.tscn

func _ready() -> void:
	_run.call_deferred()


func _ucgen(n: Node) -> int:
	var t := 0
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		if m == null:
			continue
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			var ix = a[Mesh.ARRAY_INDEX]
			t += ((ix as PackedInt32Array).size() if ix != null and (ix as PackedInt32Array).size() > 0 else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return t


func _run() -> void:
	GameState.autotest = true
	var ids: Array = ["phone", "lighter", "book", "chickpeas", "powerbank"]
	GameState.bag.assign(ids)
	var t0 := Time.get_ticks_usec()
	var p := Player.new()
	add_child(p)
	await get_tree().process_frame
	var kur_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var en := 0.0
	var top := 0
	for tur in 3:
		for i in range(1, ids.size() + 1):
			p.select_item(i)
			var last := Time.get_ticks_usec()
			var t := 0.0
			while t < 0.6:
				await get_tree().process_frame
				var now := Time.get_ticks_usec()
				var d := (now - last) / 1000.0
				last = now
				t += d / 1000.0
				if tur > 0:
					en = maxf(en, d)
			if tur == 0:
				top += _ucgen(p._held_model) if is_instance_valid(p._held_model) else 0
	var all_ids: Array = Items.IDS + Items.POCKET_IDS
	var ucgen := {}
	for id in all_ids:
		var n := Items.build(id)
		ucgen[id] = _ucgen(n)
		n.free()
	print("OLCUM kip=%s oyuncu_kurulum_ms=%.1f esya_ilk_yukleme_ms=%.1f degisim_en_uzun_kare_ms=%.1f ucgen=%s" % [
		"yeni" if EsyaModel.acik() else "eski", kur_ms, EsyaModel.yukleme_us / 1000.0, en, ucgen])
	get_tree().quit()
