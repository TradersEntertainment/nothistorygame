extends Node
## Vaka Dosyası kartı: bu oyunda tutmayan her koşul yazılıyor mu (hedef olmayan sessiz koşullar da). Kareler kare/kapak/engel_*.jpg
##   ET=engel SURE=400 bash kapak.sh 15 --bekle=5 --adet=0 --kodbekle=300 --kod='var t = load("res://tests/_cevre/vaka_engel.gd").new()|ch.get_tree().root.add_child(t)|t.kos(ch)'
var iyi := true
var _say := 0
var _kat: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_kat = CanvasLayer.new()
	_kat.layer = 120
	add_child(_kat)
	if get_tree().current_scene == self:      # görüntüsüz: bassiz.sh res://tests/_cevre/vaka_engel.tscn
		kos.call_deferred(null)


func _bak(ad: String, kosul: bool, ek: Variant = "") -> void:
	_say += 1
	if not kosul and _say < 5000 or ":" in ad:
		print("ENGEL %s %s | %s" % ["ok" if kosul else "HATA", ad, ek])
	iyi = iyi and kosul


func _ac(son: String, o: Dictionary, f: Dictionary) -> FinalReview:
	var fl := {"siege_side": "B", "sadakat": 60, "hn_rel": 0, "direnc": 0, "buro_baskisi": 0, "world_fixed": true}
	fl.merge(f, true)
	GameState._snapshots = {}
	for ch: int in range(1, 13) + [13, 14, 15] + Siege.chapters("B") + [Siege.BUREAU]:
		if ch < 10 or ch == 15 or o.has(ch) or ch == Siege.BUREAU:
			GameState._snapshots[ch] = {"flags": fl.duplicate()}
	var r := FinalReview.new()
	r.final_id = son
	r.outcomes = o
	r.flags = fl
	_kat.add_child(r)
	return r


func _kart(r: FinalReview, fid: String) -> Array:
	var ad := tr("UI_CH15_FINAL_" + fid.to_upper())
	for g in r.find_children("*", "GridContainer", true, false):
		for k in g.get_children():
			var y: Array = k.find_children("*", "Label", true, false).map(func(l): return l.text)
			if y.has(ad) or y.has("✓ " + ad):
				return [k, y]
	return [null, []]


## Kartların hepsinde: oynanmış bölümün tutmayan adımı yazılı mı, aynı satır iki kez var mı, tutan sessiz adım yazılmış mı
func _denet(r: FinalReview, ad: String) -> void:
	for fid: String in FinalReview.ROUTES:
		if fid == r.final_id:
			continue
		var y: Array = _kart(r, fid)[1]
		var taraf := FinalReview.route_side(FinalReview.ROUTES[fid])
		var kac := {}
		for s: String in y:
			kac[s.substr(2)] = int(kac.get(s.substr(2), 0)) + 1
		var tutmaz := {}
		for step: Dictionary in FinalReview.ROUTES[fid]:
			if r.outcomes.has(int(step["ch"])) and not FinalReview.step_ok(step, r.outcomes, r.flags):
				tutmaz[r._step_text(step, taraf)] = true
		for t: String in tutmaz:
			_bak("%s %s eksik koşul" % [ad, fid], kac.get(t, 0) == 1, "%s x%d" % [t, kac.get(t, 0)] if kac.get(t, 0) != 1 else "")
		for step: Dictionary in FinalReview.ROUTES[fid]:
			var t := r._step_text(step, taraf)
			if (step.get("sus", false) or step.has("eger")) and FinalReview.step_ok(step, r.outcomes, r.flags) and not tutmaz.has(t):
				_bak("%s %s gereksiz satır" % [ad, fid], not kac.has(t), t)


func _cek(r: FinalReview, fid: String, ad: String) -> void:
	for i in 6:
		await get_tree().process_frame
	var k: Array = _kart(r, fid)
	var sc := (k[0] as Control).get_parent().get_parent() as ScrollContainer
	sc.scroll_vertical = int((k[0] as Control).position.y)
	for i in 4:
		await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/engel_%s.jpg" % ad, 0.92)
	print("ENGEL KART %s %s :: %s" % [ad, fid, " || ".join(k[1])])


func kos(_ch: Node) -> void:
	if DisplayServer.get_name() == "headless":
		await _rastgele(200)      # görüntüsüz koşu yalnız rastgele oyunları sınar (süre 170 sn)
		return
	var ortak := {2: "2.1", 3: "3.4", 5: "5.4", 6: "6a.1", 7: "7.1", 8: "8.4", 9: "9.6", 10: "10O.2", 11: "11.5", 14: "14.1", 17: "17.1",
		20: "20.3", 21: "21.2", 22: "22.2", 23: "23.1", 24: "24.1", 26: "26.1", 27: "27.2"}
	# 1) Saçaktaki Çocuk: 27.2 hedef, 13.4 gizliydi
	var o := ortak.duplicate()
	o.merge({12: "12.1", 13: "13.4"})
	var r := _ac("pyjama_rescue", o, {"world_fixed": false})
	_denet(r, "sacak")
	await _cek(r, "eaves_child", "sacak")
	r.queue_free()
	# 2) Kimse Fark Etmedi: Nihat adımı hedef, 13.4 gizliydi
	o = ortak.duplicate()
	o.merge({12: "12.3", 13: "13.4"})
	r = _ac("pyjama_rescue", o, {})
	_denet(r, "fark")
	await _cek(r, "nobody_noticed", "fark")
	r.queue_free()
	# 3) Sultan'ın Tamiri: 12 hedef, Hikmet 1453'te kaldı (13.5) istifayı kapatıyor
	o = ortak.duplicate()
	o.merge({12: "12.1", 13: "13.5", 11: "11.5"})
	r = _ac("ordinary_monday", o, {"hn_rel": 1, "hikmet_fate": "H3", "world_fixed": false})
	_denet(r, "kaldi")
	await _cek(r, "sultans_repair", "kaldi")
	var kaldi: String = r._step_text({"ch": 13, "not": ["13.5"]})
	_bak("kaldi: 13.5 bir kez", (_kart(r, "sultans_repair")[1] as Array).filter(func(s): return s.ends_with(kaldi)).size() == 1, kaldi)
	_bak("kaldi: istifa kartında bir kez", (_kart(r, "time_repair")[1] as Array).filter(func(s): return s.ends_with(kaldi)).size() == 1)
	r.queue_free()
	# 4) Bizans'a yardım + tutuklanma: 13 oynanmadı, birlikte dönüş yasağı yazılmamalı; yardım yazılmalı
	o = ortak.duplicate()
	o.merge({8: "8.1", 9: "9.4", 10: "10H.1", 11: "11.1", 14: "14.3"}, true)
	r = _ac("night_shift", o, {"direnc": 2})
	_denet(r, "tutuk")
	await _cek(r, "nobody_noticed", "tutuk")
	var birlikte: String = r._step_text(FinalReview.YALNIZ)
	_bak("tutuk: görülmeyen 13'ün yasağı yok", (_kart(r, "nobody_noticed")[1] as Array).filter(func(s): return s.ends_with(birlikte)).is_empty())
	r.queue_free()
	await _rastgele(4)


## Rastgele oyunlar: koşulu tutmayan her adım yazılı mı
func _rastgele(adet: int) -> void:
	var o := {}
	var r: FinalReview
	var bas := Time.get_ticks_msec()
	var kac := 0
	var sec := {2: ["2.1", "2.3"], 3: ["3.1", "3.2", "3.4"], 6: ["6a.1", "6a.2", "6a.3", "6b.1", "6b.4"], 7: ["7.1", "7.2"], 8: ["8.1", "8.2", "8.3", "8.4"],
		9: ["9.1", "9.2", "9.4", "9.5", "9.6"], 10: ["10O.1", "10Z.1", "10B.3", "10H.1", "10A.1", "10G.1"], 11: ["11.1", "11.2", "11.4", "11.5"],
		12: ["12.1", "12.2", "12.3", "12.4", "12.6"], 17: ["17.1", "17.2"], 20: ["20.1", "20.3"], 21: ["21.1", "21.2"], 22: ["22.1", "22.2"],
		23: ["23.1", "23.2"], 24: ["24.1", "24.2"], 26: ["26.1", "26.3"], 27: ["27.1", "27.2"], 13: ["13.1", "13.2", "13.3", "13.4", "13.5"], 14: ["14.1", "14.2", "14.4", "14.5"]}
	for n in adet:
		if Time.get_ticks_msec() - bas > 100000:
			break
		kac += 1
		o = {5: "5.4"}
		for ch: int in sec:
			o[ch] = (sec[ch] as Array).pick_random()
		if o[11] == "11.1":
			o.erase(12)
			o.erase(13)
		var son: String = FinalReview.ROUTES.keys().pick_random()
		r = _ac(son, o, {"direnc": randi() % 3, "hn_rel": randi() % 3 - 1, "nihat_dismissed": randf() < 0.3, "niko_friend": randf() < 0.3,
			"byz_reasserted": randf() < 0.3, "nihat_rulefree": randf() < 0.3, "hikmet_fate": "H3" if o.get(13, "") == "13.5" else "H1", "world10": "W1"})
		_denet(r, "rast%d" % n)
		r.free()
	print("ENGELDENE %s oyun=%d sinama=%d" % ["PASS" if iyi else "FAIL", kac, _say])
	get_tree().quit(0 if iyi else 1)
