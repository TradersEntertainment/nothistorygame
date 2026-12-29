class_name Akis
extends Node
## AKIŞ OKUYUCU: tanımdaki "adimlar"ı sırayla koşar. Her "tur" bir dosyadır: kod/adim/<tur>.gd, içinde func kos(d: Demo, a: Dictionary).
## Yeni tür = yeni dosya; burada değişiklik gerekmez. "yalniz": {"care": "yetismedi"} tutmuyorsa ve "hazir": false ise adım atlanır.
## Başka adımdan başlamak: adresin sonuna ?adim=atis3 (önceki adımların sonucu "hazirla" ile kurulur).

signal adim_basladi(ad: String)
var simdi := ""
var ayar := {}               # koşan adımın tanımdaki satırı


func kos(d: Demo, bas: String) -> void:
	var ler: Array = d.tanim["adimlar"]
	var i0 := 0
	for i in ler.size():
		if ler[i]["ad"] == bas:
			i0 = i
	for i in i0:      # atlanan adımların izi
		var t := _tur(ler[i])
		if t != null and t.has_method("hazirla"):
			t.call("hazirla", d, ler[i])
	for i in range(i0, ler.size()):
		var a: Dictionary = ler[i]
		if not bool(a.get("hazir", true)):
			print("OLC ADIM %s ATLANDI (henuz yapilmadi)" % a["ad"])
			continue
		if not _uyar(d, a.get("yalniz", {})):
			continue
		var t := _tur(a)
		if t == null:
			print("HATA adim turu yok: ", a["tur"])
			continue
		ayar = a
		simdi = a["ad"]
		adim_basladi.emit(simdi)
		if a.has("muzik"):
			d.ses.muzik(a["muzik"])
		await t.call("kos", d, a)
		d.istek = {}
	simdi = ""
	ayar = {}


func _tur(a: Dictionary) -> Object:
	var y := "res://kod/adim/%s.gd" % a["tur"]
	return (load(y) as GDScript).new() if ResourceLoader.exists(y) else null


func _uyar(d: Demo, k: Dictionary) -> bool:
	for x: String in k:
		if d.durum.get(x) != k[x]:
			return false
	return true
