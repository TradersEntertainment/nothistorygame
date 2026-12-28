extends Node
## Müzik denemesi: hangi bölümde hangi gerilim düzeyi hangi parçayı çalar; yükselen parçaların döngü dikişi kaydedilir.
## Koşma: <motor> --headless --path C:/oyun/otr res://tests/_cevre/muzik_dene.tscn   Kayıt: DIKIS=<klasör> verilirse <parça>.wav

func _ready() -> void:
	await get_tree().create_timer(0.5).timeout
	for b in ["chapter26", "chapter26o", "chapter30", "chapter30o", "chapter36b", "chapter32o", "chapter20o", "chapter22o", "chapter37o", "chapter0", "chapter39o", "chapter5", "chapter8", "chapter9"]:
		Audio._scene_path = "res://scenes/%s.tscn" % b
		Audio._int_base = ""
		Audio._int_level = 0
		var s := PackedStringArray()
		for taban in ["walls_night", ""]:
			Audio.music(Audio.CHAPTER_MUSIC.get(b, ""), 0.0)
			for i in 4:
				Audio.intensity(i, taban)
				var st: AudioStream = Audio._music[Audio._cur].stream
				s.append("%s(%s)" % [Audio.current_music(), Audio._parca(Audio.current_music()) if st != null else "SESSIZ"])
			s.append("|")
		Audio.music("tension", 0.0)
		print("MUZIK ", b, " ", " ".join(s), " gerilim=", Audio._parca("tension"))
	var yer := OS.get_environment("DIKIS")
	if yer != "":
		var kayit := AudioEffectRecord.new()
		var bus := AudioServer.get_bus_index("Music")
		AudioServer.add_bus_effect(bus, kayit)
		Audio._scene_path = "res://scenes/chapter26.tscn"
		for ad: String in Audio.AKIS:
			for bo in (Audio.AKIS[ad] as Array).size():      # her geçişin 5 sn öncesi ve 7 sn sonrası
				Audio.music("", 0.0)
				await get_tree().create_timer(0.3).timeout
				Audio.music(ad, 0.0)
				await get_tree().create_timer(0.2).timeout
				Audio._akis_i = bo
				var ob: Array = Audio.AKIS[ad][bo]
				var so: Array = Audio.AKIS[ad][mini(bo + 1, Audio.AKIS[ad].size() - 1)]
				var pl: AudioStreamPlayer = Audio._music[Audio._cur]
				pl.stream = Audio._load(Audio.KUSATMA_DIR + String(ob[0]) + ".res", false)
				pl.volume_db = Audio.MUSIC_DB
				pl.play(float(ob[2]) - 5.0)
				kayit.set_recording_active(true)
				await get_tree().create_timer(12.0).timeout
				kayit.set_recording_active(false)
				var p: AudioStreamPlayer = Audio._music[Audio._cur]
				print("DIKIS ", ad, bo, " yer=%.1f beklenen~%.1f" % [p.get_playback_position(), float(so[1]) + 7.0], " obur_caliyor=", Audio._music[1 - Audio._cur].playing, " duzey=%.1f" % p.volume_db,
					" kayit=", kayit.get_recording().save_to_wav(yer.path_join("%s%d.wav" % [ad, bo])))
	print("MUZIK BITTI")
	get_tree().quit()
