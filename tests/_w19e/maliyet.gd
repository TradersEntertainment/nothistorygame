extends Node3D
## W19E maliyet ölçüsü: N kişi (modeller döngüyle) 2 sıra halinde, kamera yakında (seyreltme 1); isteğe bağlı yürüyüş ve
## konuşma. Sabit adımda (--fixed-fps 30; headless kareler beklemeden koşar) ısınmadan sonra iki kare arası duvar saati
## (Performance TIME_PROCESS saniyede bir güncelleniyor) ortalama/ortanca/p90.
## godot --headless --path <proj> --fixed-fps 30 res://tests/_w19e/maliyet.tscn -- [n=20] [modeller=a,b] [sure=10]
##   [isin=3] [yuru=1] [konus=1] [tohum=7]
## Karşılaştırma: aynı koşu GDERI_SARK0=1 (sarkıtma yok) ve HEAD; fark / kişi = sarkıtmanın kişi başı kare maliyeti.
var _kisiler: Array = []
var _t := 0.0
var _ms: Array = []


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	seed(int(_arg("tohum", "7")))
	KumOva.kur(self)
	var kam := Camera3D.new()
	add_child(kam)
	var adlar := _arg("modeller", "fatih,nihat2,asker_yeniceri,theodoros,hikmet,osm_ulema,biz_kadin2,biz_erkek4,sipahi,azap").split(",")
	var n := int(_arg("n", "20"))
	for i in n:
		var s := Person.new({"coat": Color("6a5a4a")})
		s.set_meta("gderi_model", adlar[i % adlar.size()])
		s.set_meta("no_chat", true)
		add_child(s)
		s.position = Vector3(-4.5 + (i % 10) * 1.0, 0, -1.5 * (i / 10))
		_kisiler.append(s)
	kam.position = Vector3(0, 1.6, 6.0)
	kam.look_at(Vector3(0, 1.0, -1.0), Vector3.UP)
	kam.current = true
	var sure := float(_arg("sure", "10"))
	var isin := float(_arg("isin", "3"))
	var yuru := _arg("yuru") == "1"
	var konus := _arg("konus") == "1"
	var t0 := Time.get_ticks_usec()
	while _t < sure:
		await get_tree().process_frame
		var t1 := Time.get_ticks_usec()
		var gec := float(t1 - t0) / 1000.0
		t0 = t1
		var dt := get_process_delta_time()
		_t += dt
		if yuru:
			for s: Person in _kisiler:
				# yerinde ileri-geri yürüyüş (kamera uzaklığı değişmesin): 2 sn ileri, 2 sn geri
				var yon := 1.0 if int(_t / 2.0) % 2 == 0 else -1.0
				s.global_rotation = Vector3(0, 0.0 if yon > 0.0 else PI, 0)
				s.position.z += yon * 1.2 * dt
		if konus:
			for s: Person in _kisiler:
				var k := fmod(_t, 6.0) < 3.0
				if s.get("talking") != k:
					s.set("talking", k)
		if _t >= isin:
			_ms.append(gec)
	_ms.sort()
	var top := 0.0
	for v in _ms:
		top += v
	print("MALIYET n=%d kare=%d ort_ms=%.3f ortanca_ms=%.3f p90_ms=%.3f" % [n, _ms.size(), top / maxf(_ms.size(), 1),
		_ms[_ms.size() / 2] if _ms.size() > 0 else 0.0, _ms[int(_ms.size() * 0.9)] if _ms.size() > 0 else 0.0])
	get_tree().quit()
