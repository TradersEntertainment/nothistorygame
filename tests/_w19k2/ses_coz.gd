extends Node
## W19K2 tur 1: oyunun ses çözümlemesinin (Rig.jest_ses_coz, jest planının durak/vurgu çizelgesi) dökümü; ffmpeg'li bağımsız
## çizelgeyle karşılaştırma: python3 tools/jest/ses_cizelge.py --dil tr --karsilastir <cikti>. Ayrıca iş parçacığı yolunu
## (Rig._ses_coz_al) ve süreyi ölçer.
##   godot --headless --path . res://tests/_w19k2/ses_coz.tscn -- anahtarlar=<dosya: satır başına bir anahtar> cikti=<dosya>


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	var keys := FileAccess.get_file_as_string(_arg("anahtarlar")).split("\n", false)
	var f := FileAccess.open(_arg("cikti"), FileAccess.WRITE)
	var karis := AudioServer.get_mix_rate()
	var us := 0
	var sn := 0.0
	for k in keys:
		var yol := Rig._ses_yol(k.strip_edges())
		if not ResourceLoader.exists(yol):
			continue
		var akim := load(yol) as AudioStream
		var t0 := Time.get_ticks_usec()
		var r := Rig.jest_ses_coz(akim, karis)
		us += Time.get_ticks_usec() - t0
		sn += akim.get_length()
		f.store_line("%s %s" % [k.strip_edges(), JSON.stringify(r)])
	# İş parçacığı yolu: ilk çağrı null (başladı), tamamlanınca sonuç doğrudan çözümlemeyle aynı
	var yol0 := Rig._ses_yol(keys[0].strip_edges())
	var ilk = Rig._ses_coz_al(yol0)
	var kare := 0
	while Rig._ses_coz_al(yol0) == null and kare < 300:
		await get_tree().process_frame
		kare += 1
	var es: bool = JSON.stringify(Rig._ses_coz_al(yol0)) == JSON.stringify(Rig.jest_ses_coz(load(yol0), karis))
	print("SESCOZ %d replik, %.1f sn ses, %.2f ms / ses sn | iş parçacığı: ilk %s, %d karede hazır, doğrudanla aynı %s" % [
		keys.size(), sn, us / 1000.0 / maxf(sn, 0.001), str(ilk), kare, str(es)])
	f.close()
	get_tree().quit()
