extends RefCounted
## KİŞİ ÖNDEN (ortak parça): oyun sürerken sahneye girecek kişi, sırası gelmeden (bölüm kartı ya da konuşma sürerken) karede bir kişi gizli kurulur
## ve modelini giyer; sırası gelince yalnız gösterilir. Kişi kurup giydirmek 15-40 ms: birkaçı aynı karede kurulunca oyun takılıyordu.
##   const OndenKisi := preload("res://scripts/veri/onden_kisi.gd")
##   OndenKisi.hazirla(self, "kadri", _kadri_yap)        # _kadri_yap() -> Node3D: kişiyi kurar, `self`in altına koyar, döndürür; beklenmez
##   kadri = OndenKisi.al(self, "kadri", _kadri_yap)     # hazırsa gösterir, değilse o anda kurar
## Alınmayan kişi gizli ve durmuş kalır, sahneyle birlikte gider.


static func _liste(d: Node) -> Dictionary:
	if not d.has_meta("onden_kisi"):
		d.set_meta("onden_kisi", {"sira": {}, "kisi": {}, "kuruyor": false})
	return d.get_meta("onden_kisi")


static func hazirla(d: Node, ad: String, yap: Callable) -> void:
	var t := _liste(d)
	var sira: Dictionary = t["sira"]
	var kisi: Dictionary = t["kisi"]
	if sira.has(ad) or is_instance_valid(kisi.get(ad)):
		return
	sira[ad] = yap
	if t["kuruyor"]:
		return
	t["kuruyor"] = true
	var agac := d.get_tree()
	while not sira.is_empty():
		await agac.process_frame      # kare başında kurulan kişi o karede işlenir (modelini giyer), sonraki kare başında durur
		if not is_instance_valid(d) or not d.is_inside_tree():
			return
		if sira.is_empty():
			break
		var a: String = sira.keys()[0]
		var k: Node3D = (sira[a] as Callable).call()
		sira.erase(a)
		k.visible = false
		kisi[a] = k
		await agac.process_frame
		if is_instance_valid(k) and kisi.get(a) == k:
			k.process_mode = Node.PROCESS_MODE_DISABLED
	t["kuruyor"] = false


static func al(d: Node, ad: String, yap: Callable) -> Node3D:
	var t := _liste(d)
	(t["sira"] as Dictionary).erase(ad)
	var k: Variant = (t["kisi"] as Dictionary).get(ad)
	(t["kisi"] as Dictionary).erase(ad)
	if not is_instance_valid(k):
		return yap.call()
	(k as Node3D).process_mode = Node.PROCESS_MODE_INHERIT
	(k as Node3D).visible = true
	return k
