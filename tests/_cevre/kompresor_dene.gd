extends Node3D
## Godot kompresörünün gerçek kısması (EFEKT): saf ses bilinen düzeyde verilir, çıkışı ölçülür; yazılan oran ile gerçekleşen oran karşılaştırılır.
## Sonra konuşma düzeyinde bir ses Voice yolundan geçerken efekt ve müzik yollarının kaç dB indiği ölçülür.
##   SURE=235 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/kompresor_dene.tscn [--muzik]

func _ready() -> void:
	await get_tree().create_timer(2.0).timeout
	var b := AudioServer.bus_count
	AudioServer.add_bus(b)
	AudioServer.set_bus_name(b, "Dene")
	var k := AudioEffectCompressor.new()
	k.threshold = -12.0
	k.attack_us = 4000.0
	k.release_ms = 250.0
	AudioServer.add_bus_effect(b, k)
	var kisa := "--muzik" in OS.get_cmdline_user_args()      # yalnız müzik yolu (makine doluyken hepsi süreye sığmıyor)
	for oran: float in ([] if kisa else [1.15, 1.3, 1.5, 2.0]):
		k.ratio = oran
		var s := "KOMP oran %.2f:" % oran
		for g: float in [-18.0, -9.0, -6.0, -3.0]:
			s += "  %.0f→%.1f" % [g, await _olc("Dene", g)]
		print(s)
	for d: Array in [["Music", 0.0]] if kisa else [["SFX", 1.5], ["SFX", 1.2], ["Music", 3.0], ["Music", 1.5]]:
		var yol: String = d[0]
		if AudioServer.get_bus_index(yol) < 0:
			print("KOMP yol yok ", yol)
			continue
		for i in AudioServer.get_bus_effect_count(AudioServer.get_bus_index(yol)):
			var e := AudioServer.get_bus_effect(AudioServer.get_bus_index(yol), i) as AudioEffectCompressor
			if e != null and e.sidechain == &"Voice":
				if d[1] > 0.0:      # 0: oyunun yazdığı oran ölçülür
					e.ratio = d[1]
				else:
					d[1] = e.ratio
		var sus := await _olc(yol, -20.0)
		var s := "KOMP %s oran %.1f konuşmasız %.1f" % [yol, d[1], sus]
		for v: float in [-30.0, -24.0, -18.0, -12.0]:
			var p := _cal("Voice", v)
			s += "  | söz tepesi %.0f: %.1f dB" % [v, await _olc(yol, -20.0) - sus]
			p.queue_free()
			await get_tree().create_timer(1.6).timeout
		print(s)
	print("KOMP bitti")
	get_tree().quit()


func _cal(yol: String, tepe: float) -> AudioStreamPlayer:
	var w := AudioStreamWAV.new()
	var v := PackedByteArray()
	v.resize(44100 * 2)
	for i in 44100:
		v.encode_s16(i * 2, int(sin(TAU * 1000.0 * i / 44100.0) * db_to_linear(tepe) * 32767.0))
	w.data = v
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 44100
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = 44100
	var p := AudioStreamPlayer.new()
	p.stream = w
	p.bus = yol
	add_child(p)
	p.play()
	return p


## Yoldan çıkan sesin tepesi (dB), kısma oturduktan sonra
func _olc(yol: String, tepe: float) -> float:
	var i := AudioServer.get_bus_index(yol)
	var p := _cal(yol, tepe)
	var y := AudioEffectCapture.new()
	AudioServer.add_bus_effect(i, y)
	await get_tree().create_timer(1.0).timeout
	y.clear_buffer()
	var t := 0.0
	var n := 0
	for k in 40:      # makine doluyken ses parçası boş gelebilir: gerçek örnek toplanana dek beklenir
		await get_tree().create_timer(0.05).timeout
		for q: Vector2 in y.get_buffer(y.get_frames_available()):
			t = maxf(t, absf(q.x))
			n += 1
		if n > 4000 and t > 0.0001:
			break
	AudioServer.remove_bus_effect(i, AudioServer.get_bus_effect_count(i) - 1)
	p.queue_free()
	await get_tree().create_timer(0.7).timeout
	return linear_to_db(maxf(t, 1e-6))
