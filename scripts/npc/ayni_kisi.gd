extends RefCounted
## AYNI KİŞİ: sahnede iki gövdeyle görünen tek insan (vurulan asker ve sonra sedyede yatan) aynı modeli, aynı tonu giyer.
## Kurulum: AyniKisi.esle([asil, ikizi, …])   gövdeler ağaca eklenmeden (add_child) ÖNCE; görünüşü ilk kişi belirler
## Ayarlar: yok. Aynı renk kaftanı kuran verir; konuşan kişi ilk sırada olsun (ağzı oynayan model ondan seçilir).

const Esleme := preload("res://scripts/npc/g_deri_esleme.gd")


static func esle(govdeler: Array) -> void:
	if govdeler.is_empty():
		return
	var ad := str(Esleme.coz(govdeler[0])[0])
	for g: Node3D in govdeler:
		g.set_meta("gderi_tohum", 0)
		if ad != "":
			g.set_meta("gderi_model", ad)
