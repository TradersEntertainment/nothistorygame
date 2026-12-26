extends Node3D
## Silinen kişi bellekte bir şey bırakıyor mu. Kişi kurulur, oynatılır (konuşur, onaylar, iş yapar, eşya tutar), silinir; aynısı
## bir kez daha kurulur: ilk kişiden hâlâ yaşayan ve ikincinin tutmadığı her nesne sızıntıdır (ortak önbellek ikincide de vardır).
##   bash C:/oyun/arac/bassiz.sh res://tests/_cevre/kisi_sizinti.tscn
const Tara := preload("res://tests/_cevre/bellek_izle.gd")
const DURUM := {      # ad → [kişinin bilgisi, etkinlik, oynatma]
	"duran": [{"coat": Color("7a4a2a")}, "", ""],
	"konusan": [{"coat": Color("7a4a2a"), "mustache": true}, "", "konus"],
	"onaylayan": [{"coat": Color("3c5a34")}, "", "onay"],
	"oturan": [{"coat": Color("3c5a34"), "hat": "bork"}, "sit_ground", "konus"],
	"aletli": [{"coat": Color("7a4a2a")}, "hammer", "alet"],
	"silahli": [{"coat": Color("7a2a24"), "hat": "bork"}, "", "silah"],
	"asker konusan": [{"coat": Color("7a2a24"), "hat": "bork", "mustache": true}, "", "konus"],
	"bizansli": [{"coat": Color("5a3a6a"), "hat": "hood"}, "", "konus"],
	"kadin": [{"coat": Color("6a3a2a"), "female": true}, "", "onay"],
	"DENETIM": [{"coat": Color("7a4a2a")}, "", "dongu"],      # bilerek kurulan döngü: araç bunu bulamazsa sınama geçersizdir
	"modelli": [{"face": "tolga", "coat": Color("23262d"), "pants": Color("23262d")}, "", "konus"],
}
var _hata := 0
var _dongu: Array = []      # denetim döngüleri (WeakRef); sonunda koparılır


class Es:
	var es: Es


class Tutan extends Node:
	var tuttugu: Es


func _ready() -> void:
	seed(1453)
	var zemin := StaticBody3D.new()
	var bic := CollisionShape3D.new()
	bic.shape = WorldBoundaryShape3D.new()
	zemin.add_child(bic)
	add_child(zemin)
	var kam := Camera3D.new()
	add_child(kam)
	kam.position = Vector3(0, 1.6, 3.0)
	kam.current = true
	for ad: String in DURUM:
		var ilk := await _tur(ad)
		var iki := await _tur(ad)
		load("res://scripts/level/bellek.gd").supur()      # bölüm değişirken olduğu gibi: önbellekte bekleyen kullanılmayan kayıt sızıntı değildir
		var kalan := {}
		for id: int in ilk:
			if is_instance_id_valid(id) and not iki.has(id):
				kalan[ilk[id]] = int(kalan.get(ilk[id], 0)) + 1
		if (DURUM[ad][2] == "dongu") == kalan.is_empty():      # denetimde kalan bulunmalı, öbürlerinde bulunmamalı
			_hata += 1
		print("KISISIZINTI %s %s: %d nesne tarandi, kalan %s" % ["temiz" if kalan.is_empty() else ("bulundu" if DURUM[ad][2] == "dongu" else "KALDI"), ad, ilk.size(), kalan])
	for w: WeakRef in _dongu:
		if w.get_ref() != null:
			(w.get_ref() as Es).es = null
	print("KISISIZINTI %s %d durum, %d hata" % ["PASS" if _hata == 0 else "FAIL", DURUM.size(), _hata])
	get_tree().quit(0 if _hata == 0 else 1)


## Kişiyi kurar, bir buçuk saniye oynatır, tuttuklarını yazar ve siler; dönen: nesne kimliği → nerede durduğu
func _tur(ad: String) -> Dictionary:
	var k := Person.new((DURUM[ad][0] as Dictionary).duplicate())
	add_child(k)
	await get_tree().physics_frame
	if DURUM[ad][1] != "":
		k.set_activity(DURUM[ad][1])
	match DURUM[ad][2]:
		"konus": k.talking = true
		"onay": k.rig.onay()
		"alet": k.give_tool("hammer")
		"silah": k.equip("kilij")
		"dongu":
			var t0 := Tutan.new()
			t0.tuttugu = Es.new()
			t0.tuttugu.es = Es.new()
			t0.tuttugu.es.es = t0.tuttugu
			_dongu.append(weakref(t0.tuttugu))
			k.add_child(t0)
	var son := Time.get_ticks_msec() + 1500
	while Time.get_ticks_msec() < son:
		await get_tree().process_frame
	var t := Tara.new()
	t._tar_son = Time.get_ticks_msec() + 20000
	t._tara_dugum(k)
	var r: Dictionary = t._tar
	t.free()
	k.queue_free()
	for i in 5:
		await get_tree().process_frame
	return r
