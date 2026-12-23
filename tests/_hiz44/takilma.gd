extends Node
## HIZ 44 takılma ölçümü: bölüm oyuncu yolunda koşar (test botu ilerletir), her karenin gerçek süresi yazılır. Oyun kodu
## değişmez: bu sahne önce açılır, ölçüm düğümünü kök pencereye asar, sonra oyunun açılış sahnesine geçer.
##   godot --headless --fixed-fps 60 --path . res://tests/_hiz44/takilma.tscn -- --chapter=12 --autotest=nihat --tk=/tam/yol.csv [--tkkare=N]
## --tkprof: Godot'un betik profilcisi kare kare açılır (dinleyen: tests/_hiz44/takilma.py; işlev dökümü oradan).
## Denetimlerin oyuncudaki hâli için: tests/_hiz44/takilma_kur.py ölçüm ağacı kurar (DENETIM=1 denetimleri yeniden açar).
## Satır: kare;sahne;süre;işleme;kuyruk;fizik;aktarım(ms);düğüm farkı;kaynak farkı;perde;ekleyen
## süre: kare başından (process_frame) sonraki kare başına. işleme: _process'ler; kuyruk: tween, zamanlayıcı, uyanan await'ler,
## ertelenen çağrılar; fizik: _physics_process. perde 1: ekran kararmış, bölüm kartı ya da yükleme perdesi (takılma görünmez).


class Olcer extends Node:
	var yol := ""
	var en := 0
	var prof := false
	var _GD = load("res://scripts/npc/g_deri.gd")
	var _bas := 0
	var _son := 0
	var _fiz := 0
	var _fiz_t := 0
	var _no := 0
	var _kayit := PackedStringArray()
	var _dn := 0
	var _dr := 0
	var _ek := {}
	var _satir := ""
	var _f: FileAccess

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_priority = 2000000
		process_physics_priority = 2000000
		_f = FileAccess.open(yol, FileAccess.WRITE)
		get_tree().process_frame.connect(_kare)
		get_tree().physics_frame.connect(func(): _fiz_t = Time.get_ticks_usec())
		get_tree().node_added.connect(_eklendi)
		if prof:
			EngineDebugger.profiler_enable("servers", true, [16384, false])

	func _eklendi(n: Node) -> void:
		var z := PackedStringArray()
		var a := n
		while a != null and z.size() < 2:
			if a.get_script():
				z.append((a.get_script() as Script).resource_path.get_file().get_basename())
			a = a.get_parent()
		var k := "<".join(z) if not z.is_empty() else "?"
		_ek[k] = int(_ek.get(k, 0)) + 1

	func _physics_process(_d: float) -> void:
		_fiz += Time.get_ticks_usec() - _fiz_t

	func _process(_d: float) -> void:
		_son = Time.get_ticks_usec()

	func _kare() -> void:
		var t := Time.get_ticks_usec()
		if _bas > 0:
			var dn := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
			var dr := int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
			var top := ""
			var tn := 0
			for k in _ek:
				if int(_ek[k]) > tn:
					tn = int(_ek[k])
					top = k
			var sc := get_tree().current_scene
			_kayit.append("%d;%s;%.3f;%.3f;%.3f;%.3f;%.3f;%d;%d;%d;%s" % [_no, sc.scene_file_path.get_file().get_basename() if sc else "-",
				(t - _bas) / 1000.0, (_son - _bas) / 1000.0, (t - _son - _fiz) / 1000.0, _fiz / 1000.0, float(_GD.son_us) / 1000.0,
				dn - _dn, dr - _dr, int(_perde()), "%s x%d" % [top, tn] if tn > 0 else "-"])
			_dn = dn
			_dr = dr
			if _kayit.size() >= 300:
				_yaz()
			if en > 0 and _kayit_n >= en:
				print("TAKILMA bitti kare=%d" % _kayit_n)
				_yaz()
				get_tree().quit()
			_kayit_n += 1
		_ek.clear()
		_fiz = 0
		_no = Engine.get_process_frames()
		_bas = Time.get_ticks_usec()
		_son = _bas
	var _kayit_n := 0

	func _perde() -> bool:
		if GameState.changing or LoadingScreen.current != null:
			return true
		var hud := get_tree().get_first_node_in_group("hud")
		if hud == null:
			return true
		var fade = hud.get("_fade")
		var card = hud.get("_card")
		return (fade is ColorRect and (fade as ColorRect).color.a > 0.6) or (card is Control and (card as Control).get_child_count() > 0)

	func _yaz() -> void:
		if _f != null and not _kayit.is_empty():
			_f.store_string("\n".join(_kayit) + "\n")
			_f.flush()
		_kayit.clear()

	func _exit_tree() -> void:
		_yaz()


func _ready() -> void:
	var o := Olcer.new()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tk="):
			o.yol = a.trim_prefix("--tk=")
		elif a.begins_with("--tkkare="):
			o.en = int(a.trim_prefix("--tkkare="))
		elif a == "--tkprof":
			o.prof = true
	seed(7)
	get_tree().root.add_child.call_deferred(o)
	get_tree().change_scene_to_file.call_deferred("res://scenes/main.tscn")
