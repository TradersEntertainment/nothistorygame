extends Node3D
## Ana ses yolu denemesi (EFEKT): bölüm 20'nin en gür anını (şahi 115 m'den atar, gülle surun 16 m ötesine çarpar, gümbürtü) ve yakın topu iki kez
## kaydeder: ses yolunun yeni parçaları kapalıyken ve açıkken. Her kayıtta aynı dosyalar aynı perdede çalar (çeşitler sırayla döndüğü için
## ilk ölçüm başka başka kayıtları karşılaştırıyordu); ikinci tur ölçümün kendi oynamasını gösterir. Ölçüm: lufs.py karisim_once karisim_sonra …
##   SURE=150 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/karisim_dene.tscn

const CIKTI := "D:/oyun_gecici/efekt_kayit/karisim_"


func _ready() -> void:
	await get_tree().create_timer(2.0).timeout
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	var sfx := AudioServer.get_bus_index("SFX")
	var ana := AudioServer.get_bus_index("Master")
	var lim: AudioEffectHardLimiter = null
	for i in AudioServer.get_bus_effect_count(ana):
		if AudioServer.get_bus_effect(ana, i) is AudioEffectHardLimiter:
			lim = AudioServer.get_bus_effect(ana, i)
	for tur: String in ["once", "sonra", "once2", "sonra2"]:
		var hal := tur.trim_suffix("2")
		for i in AudioServer.get_bus_effect_count(sfx):
			var e := AudioServer.get_bus_effect(sfx, i)
			if e is AudioEffectHighPassFilter or e is AudioEffectCompressor and (e as AudioEffectCompressor).sidechain == &"":
				AudioServer.set_bus_effect_enabled(sfx, i, hal == "sonra")
		if hal == "once":
			if not lim.has_meta("yeni"):
				lim.set_meta("yeni", [lim.ceiling_db, lim.pre_gain_db])
			lim.ceiling_db = -0.5
			lim.pre_gain_db = 0.0
		else:
			lim.ceiling_db = lim.get_meta("yeni")[0]
			lim.pre_gain_db = lim.get_meta("yeni")[1]
		for a: String in ["sahi", "gulle_duvar", "gumbur", "top"]:
			Audio._cesit_n[a] = [1, 0]      # hep _1
		var k := {}
		for y: Array in [["hep", ana], ["efekt", sfx]]:
			var r := AudioEffectRecord.new()
			r.format = AudioStreamWAV.FORMAT_16_BITS
			AudioServer.add_bus_effect(y[1], r)
			r.set_recording_active(true)
			k[y[0]] = [r, y[1]]
		seed(20)
		Audio.sfx_at("sahi", Vector3(0, 0, -115), 2.5)
		await get_tree().create_timer(0.75).timeout
		seed(21)
		Audio.sfx_at("gulle_duvar", Vector3(0, 0, -16), -5.0)
		seed(22)
		Audio.sfx("gumbur", 0.7)
		await get_tree().create_timer(5.0).timeout
		seed(23)
		Audio.sfx_at("top", Vector3(0, 0, -12), 6.0)
		await get_tree().create_timer(5.0).timeout
		for ad: String in k:
			(k[ad][0] as AudioEffectRecord).set_recording_active(false)
			(k[ad][0] as AudioEffectRecord).get_recording().save_to_wav(CIKTI + tur + "_" + ad + ".wav")
			AudioServer.remove_bus_effect(k[ad][1], AudioServer.get_bus_effect_count(k[ad][1]) - 1)
	print("KARISIM bitti ", Audio.sayac)
	get_tree().quit()
