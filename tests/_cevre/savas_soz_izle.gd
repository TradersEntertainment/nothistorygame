extends RefCounted
## Savaş ekibi: ayak üstü sözü ne bekletiyor? Söz kapısının durumu değiştikçe yazılır
func kos(ch: Node, _pl: Player) -> void:
	ch.set_meta("_soz_izle", self)      # tutulmazsa ilk await'te silinir
	var hud: Hud = ch.get("hud")
	var once := ""
	var t := 0.0
	while is_instance_valid(ch) and ch.is_inside_tree():
		await ch.get_tree().process_frame
		t += ch.get_process_delta_time()
		var v: AudioStreamPlayer = hud.get("_voice")
		var s := "zincir=%s say=%s acik=%s bark=%s calan=%s ses=%s acil=%s durak=%s" % [hud._chain_running, hud._say_waiting, hud.line_open, hud._bark_busy, v.playing,
			v.stream.resource_path.get_file() if v.stream else "-", hud._acil, ch.get_tree().paused]
		if s != once:
			once = s
			print("SOZKAPI t=%.1f gercek=%.1f %s" % [t, Time.get_ticks_msec() / 1000.0, s])
