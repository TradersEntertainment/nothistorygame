extends RefCounted
## Nöbet sırası: bir yolun ya da salonun yanına dizilmiş, içe bakan nöbetçiler. Yürüyen, sütun ve kapı aralarına yer yer konur.
## Kurmak: load("res://scripts/level/nobet_sirasi.gd").kur(host, kok, [{"x": [0.5, 2.0], "z": -3.75, "yon": 0.0}, …], ayar)
## Sıra: x (dizi), z, yon (radyan; 0: +Z'ye bakar). ayar: "kisi": [[silah, model], …] (sırayla döner), "yap": Callable(host, yer, yon,
## sıra no, silah, model) -> Person, "no": ilk kişinin numarası (görünüş tohumu), "oynama": bakışların küçük farkı (radyan).

static func kur(host: Node3D, kok: Vector3, siralar: Array, ayar := {}) -> Array:
	if not ayar.has("kisi") and not ayar.has("yap"):
		push_warning("NobetSirasi: 'kisi' ya da 'yap' verilmedi, dönemin askeri bilinmiyor")
	var kisi: Array = ayar.get("kisi", [["spear", ""]])
	var yap: Callable = ayar.get("yap", _yap)
	var no := int(ayar.get("no", 0))
	var oyna := float(ayar.get("oynama", 0.09))
	var l: Array = []
	for s: Dictionary in siralar:
		for x: float in s["x"]:
			var k: Array = kisi[l.size() % kisi.size()]
			l.append(yap.call(host, kok + Vector3(x, float(s.get("y", 0.0)), float(s["z"])), float(s.get("yon", 0.0)) + oyna * sin(l.size() * 2.3), no + l.size(), k[0], k[1]))
	return l


static func _yap(host: Node3D, yer: Vector3, yon: float, no: int, silah: String, model: String) -> Person:
	return Garrison.man(host, yer, yon, no, silah, "", model)
