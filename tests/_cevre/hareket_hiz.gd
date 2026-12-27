extends Node3D
## KARE SÜRESİ: --n kişi (8: hepsi yakında ve yarısı konuşuyor; 150: 3-60 m arası kalabalık) 12 sn; işleyiş süresinin ortancası ve en iyi onda biri
## Godot --headless res://tests/_cevre/hareket_hiz.tscn -- --n=8. Önce/sonra aynı betikle, kapatma değişkenleri ortamdan (GDERI_KLIPGOVDE0=1 …)
## --ab: aynı koşuda 24 karede bir hepsi açılır/kapanır, sonra bayrak bayrak (makinenin yükü ikisine de eşit düşer; en güvenilir ölçü)
const M := ["nihat2", "fatih", "hikmet", "asker_yeniceri", "biz_kadin", "biz_erkek", "firuz", "azap", "halil", "urban"]
var n := 8
var t := 0.0
var ks: Array = []
var olc := PackedFloat32Array()
var son := 0
var ab := false
var _us := 0             # önceki karenin anı (µs)
var _ms := 0.0           # bu karenin süresi; Performance.TIME_PROCESS saniyede bir yenilenir ve o saniyenin en kötü karesidir, burada işe yaramaz
var _ev := -1            # evre: 24 karelik dilim
var _kapali := false
var _ab := {}            # bayrak -> [açık süreler, kapalı süreler]
const BAYRAK := ["hepsi", "KLIP_GOVDE", "KONUS_BAS", "KALCA_YOL", "YURU_HUY", "OMUZ", "JEST_TUR", "_ladinle", "_konusel", "_elyan0"]


func _bayrak(ad: String, acik: bool) -> void:
	var kg: GDScript = load("res://scripts/npc/konus_govde.gd")
	var gd: GDScript = load("res://scripts/npc/g_deri.gd")
	for b: String in (BAYRAK.slice(1) if ad == "hepsi" else [ad]):
		if b == "_elyan0":
			gd.set(b, not acik)
		elif b.begins_with("_"):
			gd.set(b, acik)
		else:
			kg.set(b, acik)


func _ab_adim() -> void:
	var f := Engine.get_process_frames()
	var ev := f / 24
	var ad: String = secili[(ev / 4) % secili.size()]
	if ev != _ev:
		_bayrak("hepsi", true)
		_ev = ev
		_kapali = ev % 2 == 1
		_bayrak(ad, not _kapali)
	elif f % 24 >= 6:      # ilk altı kare geçiş
		if not _ab.has(ad):
			_ab[ad] = [PackedFloat32Array(), PackedFloat32Array()]
		_ab[ad][1 if _kapali else 0].append(_ms)


func _ab_yaz() -> void:
	for ad: String in _ab:
		var o: Array = []
		for d: PackedFloat32Array in _ab[ad]:
			d.sort()
			o.append([d[d.size() / 4], d[d.size() / 2]] if d.size() > 8 else [0.0, 0.0])
		print("HIZAB n=%d %-10s açık çeyrek=%.2f orta=%.2f | kapalı çeyrek=%.2f orta=%.2f | fark çeyrek=%.2f ms (%d kare)" % [n, ad, o[0][0], o[0][1], o[1][0], o[1][1], o[0][0] - o[1][0], _ab[ad][0].size()])


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--n="): n = int(a.substr(4))
		if a == "--ab": ab = true
		if a.begins_with("--bayrak="): secili = Array(a.substr(9).split(","))
	Props.solid(self, Vector3(160, 0.2, 160), Vector3(0, -0.1, 0), Color("a89c88"))
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.6, 6), Vector3(0, 1, 0))
	cam.current = true
	var sut := 4 if n <= 10 else 15
	for i in n:
		var p := Person.new({"coat": Color("7a5a3a"), "hat": "none", "seed": i * 7 + 3})
		p.set_meta("gderi_model", M[i % M.size()])
		p.set_meta("no_chat", true)
		p.position = Vector3((i % sut - (sut - 1) * 0.5) * 1.5, 0, 2.0 - float(i / sut) * (2.0 if n <= 10 else 5.5))
		add_child(p)
		if n > 10 and i % 5 == 0:
			p.equip("spear")
		ks.append(p)


func _process(delta: float) -> void:
	t += delta
	var us := Time.get_ticks_usec()
	_ms = (us - _us) / 1000.0
	_us = us
	for i in ks.size():
		ks[i].talking = t > 6.0 and (i % 2 == 0 if n <= 10 else i % 12 == 0)
	if ab and t > 8.0:
		_ab_adim()
		if Time.get_ticks_msec() > 205000 or Engine.get_process_frames() / 24 >= _ab_bit():      # koşu 240 sn'de kesilir
			_ab_yaz()
			OS.kill(OS.get_process_id())
		return
	if t > 8.0:
		olc.append(_ms)
	if t > 20.0:
		olc.sort()
		print("HAREKETHIZ n=%d kare=%d ortanca=%.2f ms en iyi %%10=%.2f ms %%90=%.2f ms" % [n, olc.size(), olc[olc.size() / 2], olc[olc.size() / 10], olc[olc.size() * 9 / 10]])
		OS.kill(OS.get_process_id())


var _bit := -1


## İki tam tur (her bayrak 12 dilim) sonunda biter
func _ab_bit() -> int:
	if _bit < 0:
		_bit = Engine.get_process_frames() / 24 + BAYRAK.size() * 12
	return _bit


var secili: Array = BAYRAK      # --bayrak=hepsi,KLIP_GOVDE: yalnız bunlar (kalabalıkta süre yetmiyor)
