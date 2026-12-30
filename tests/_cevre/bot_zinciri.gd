extends Node
## BOT ZİNCİRİ: birkaç bölümün kendi botunu tek süreçte art arda koşar (kuyrukta tek yer, tek açılış). Her bölüm temiz oyunla başlar
## (scripts/boot.gd'nin --chapter yolu gibi), sonucu beklenenle karşılaştırılır.
##   UZUN=1 SURE=600 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/bot_zinciri.tscn --autotest --sira=8y:8Y.1,9/hikmet:9.1,10/fail:10O.2
## Sıra: bölüm[/varyant]:beklenen sonuç. SON iş bölümün kendi raporuyla biter (ayrıntılı PASS ölçütü); öncekilerde yalnız sonuca
## bakılır, çünkü rapor oyunu kapatır. --takili=240: bir bölüm bu kadar saniyede bitmezse evresi ve oyuncunun yeri yazılır, sıradakine
## geçilir (dolu makinede dakikalar süren kurulum donmaları sayılmaz: kare başına en çok 1 sn).

var surucu := false
var isler: PackedStringArray = []
var i := -1
var bolum := ""
var varyant := ""
var beklenen := ""
var yol := ""
var sahne: Node
var bas := 0
var acildi := 0
var sonuc := ""
var takili := 240.0
var gecen := 0.0      # donmasız süre
var onceki := 0


func _ready() -> void:
	if not surucu:
		var r: Node = (load("res://tests/_cevre/bot_zinciri.gd") as GDScript).new()
		r.surucu = true
		r.name = "BotZinciri"
		get_tree().root.add_child.call_deferred(r)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sira="):
			isler = a.trim_prefix("--sira=").split(",", false)
		elif a.begins_with("--takili="):
			takili = float(a.trim_prefix("--takili="))
	get_tree().node_removed.connect(_cikan)
	GameState.sonuc_yazildi.connect(_sonuc_bak)
	_siradaki.call_deferred()


func _siradaki() -> void:
	i += 1
	if i >= isler.size():
		print("AUTOTEST ZINCIR bitti, %d bölüm" % isler.size())
		get_tree().quit()
		return
	var p := isler[i].split(":")
	var ad := p[0].split("/")
	bolum = ad[0]
	varyant = ad[1] if ad.size() > 1 else ""
	beklenen = p[1] if p.size() > 1 else ""
	yol = "res://scenes/chapter%s.tscn" % bolum
	GameState.reset_run()
	GameState.autotest = true
	GameState.autotest_variant = varyant
	Engine.time_scale = 1.0
	var ch := bolum.to_int()
	if ch in preload("res://scripts/bolum_sirasi.gd").ORDER:
		GameState.ensure_defaults_for(12)
		if bolum.ends_with("o"):
			GameState.flags["siege_side"] = "O"
	elif ch > 1:
		GameState.ensure_defaults_for(mini(ch, GameState.LATEST_CHAPTER))
	sonuc = ""
	GameState.son_sonuc = {}
	sahne = null
	bas = Time.get_ticks_msec()
	onceki = bas
	gecen = 0.0
	var em := load("res://scripts/acikdunya/emanet.gd") as GDScript
	em.devret(get_tree().current_scene, yol)      # aynı dünya oyuncudaki gibi ayakta taşınır
	get_tree().change_scene_to_file(yol)
	for k in 4:
		await get_tree().process_frame
	if em.var_mi():
		print("EMANET istenmedi, silindi: %s" % yol)
		em.birak()


func _process(_delta: float) -> void:
	if not surucu or i < 0 or i >= isler.size():
		return
	var sn := (Time.get_ticks_msec() - bas) / 1000.0
	gecen += minf((Time.get_ticks_msec() - onceki) / 1000.0, 1.0)
	onceki = Time.get_ticks_msec()
	if gecen > takili:
		var v := is_instance_valid(sahne)
		var o = sahne.get("player") if v else null
		print("AUTOTEST ZINCIR FAIL %s/%s TAKILDI evre=%s oyuncu=%s mesgul=%s açılış=%d sn toplam=%d sn" % [bolum, varyant, str(sahne.get("phase")) if v else "yok",
			str((o as Node3D).global_position.snappedf(0.1)) if is_instance_valid(o) else "yok", str(sahne.get("_busy")) if v else "yok", acildi, sn])
		sahne = null
		_siradaki()
		return
	var sc := get_tree().current_scene
	if sc == null or sc.scene_file_path != yol:
		return
	if sahne == null:
		sahne = sc
		acildi = int(sn)
	_sonuc_bak()


## Sonuç yazıldığı anda (sinyal) ya da karede: rapor oyunu kapatmadan sıradakine geçilir, dünya oyuncudaki gibi taşınır
func _sonuc_bak() -> void:
	if sahne == null or sonuc != "" or str(GameState.son_sonuc.get("yol", "")) != yol:
		return
	sonuc = str(GameState.son_sonuc["id"])
	if i >= isler.size() - 1:
		return
	GameState.autotest_variant = "next"      # aynı karede rapor veren bölüm (12b) quit() demesin
	(load("res://scripts/acikdunya/emanet.gd") as GDScript).devret(sahne, "res://scenes/chapter%s.tscn" % isler[i + 1].split(":")[0].split("/")[0])
	sahne = null
	print("AUTOTEST ZINCIR %s %s/%s sonuç=%s beklenen=%s açılış=%d sn toplam=%d sn" % ["PASS" if sonuc == beklenen else "FAIL", bolum, varyant,
		sonuc, beklenen, acildi, (Time.get_ticks_msec() - bas) / 1000])
	_siradaki.call_deferred()


func _cikan(n: Node) -> void:
	if n != sahne or sahne == null:
		return
	sahne = null
	print("AUTOTEST ZINCIR %s %s/%s sonuç=%s beklenen=%s açılış=%d sn toplam=%d sn" % ["PASS" if sonuc == beklenen else "FAIL", bolum, varyant,
		sonuc, beklenen, acildi, (Time.get_ticks_msec() - bas) / 1000])
	if i < isler.size() - 1:
		_siradaki.call_deferred()
