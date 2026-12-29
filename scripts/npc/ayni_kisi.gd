extends RefCounted
## AYNI KİŞİ: sahnede iki gövdeyle görünen tek insan (vurulan asker ve sonra sedyede yatan) aynı modeli, aynı tonu giyer.
## Kurulum: AyniKisi.esle([asil, ikizi, …])   gövdeler ağaca eklenmeden (add_child) ÖNCE; görünüşü ilk kişi belirler
## Ayarlar: yok. Aynı renk kaftanı kuran verir; konuşan kişi ilk sırada olsun (ağzı oynayan model ondan seçilir).
##
## KOPYADAN KİŞİYE: uzaktaki donuk kopya ya da figür yaklaşınca gerçek kişiye döner. Kopya modelin asıl kumaşını giyer; gerçek kişiye çeşit kuralı
## (g_deri_cesit.gd) komşusuna bakıp başka kumaş, başka model seçiyordu: kırmızı giysili asker göz önünde maviye dönüyordu (29 Aralık).
##   AyniKisi.kopya_giysisi(kisi, model, kaftan)      # add_child'dan önce ya da AYNI karede hemen sonra; model: figürün modeli ya da AyniKisi.modeli(mmi)

const Esleme := preload("res://scripts/npc/g_deri_esleme.gd")
const Cesit := preload("res://scripts/npc/g_deri_cesit.gd")


## Donuk kopyanın (Crowd) giydiği model; siluette ve eski kuklada ""
static func modeli(mmi: MultiMeshInstance3D) -> String:
	if mmi == null or mmi.multimesh == null or mmi.multimesh.mesh == null:
		return ""
	return str(mmi.multimesh.mesh.get_meta("gderi", ""))


static func kopya_giysisi(kisi: Node3D, model: String, kaftan: Color) -> void:
	if model == "":
		return
	kisi.set_meta("gderi_model", model)
	kisi.set_meta("gderi_tohum", Esleme.ton(hash(kaftan.to_html())) * 7)      # GDeriPisir.ton_rengi ile aynı ton
	if kisi.is_inside_tree():      # ağaca çoktan girmiş: GDeri'nin kendi giydirmesi sırada önde, komşusuna bakıp başka kumaş seçerdi
		_giydir(weakref(kisi), model)
	else:
		_giydir.call_deferred(weakref(kisi), model)      # GDeri'nin kendi giydirmesinden önce sıraya girer


static func _giydir(w: WeakRef, model: String) -> void:
	var kisi := w.get_ref() as Node3D
	var g: Node = kisi.get_node_or_null("GDeri") if kisi != null and kisi.is_inside_tree() else null
	if g == null or g.get("_hazir"):
		return
	var acik := Cesit.ACIK
	Cesit.ACIK = false
	g.call("_giy")
	Cesit.ACIK = acik
	Cesit._sahne(kisi)      # yeni sahnenin ilk giyineni buysa eski sahnenin listesi burada boşalır, bu kayıt silinmez
	Cesit._kayit.append([weakref(kisi), kisi.global_position, model, 0, 0])      # sonradan gelen komşu ona bakıp başka giyinir


static func esle(govdeler: Array) -> void:
	if govdeler.is_empty():
		return
	var ad := str(Esleme.coz(govdeler[0])[0])
	for g: Node3D in govdeler:
		g.set_meta("gderi_tohum", 0)
		if ad != "":
			g.set_meta("gderi_model", ad)
