extends RefCounted
## KURULUM DENETİMİ (botlar için): belgede yazan her varlık gerçekten sahnede mi, görünen bir ağı var mı, tabur asker çiziyor mu, ufuk ve zemin geldi mi.
## Kurulum: const Denetim := preload("res://scripts/kum/denetim.gd"); for h: String in Denetim.eksikler(kum): …  ·  Denetim.kare_bos(resim)  ·  Denetim.goruste(kamera, hedef)
## Ayarlar: gizli: bilerek gizlenen varlık adları (senaryonun "gizli" listesi); onların yalnız ağı aranır, görünürlüğü değil.
## Taburun asker çizdiği, kamera ona bakarken `tabur_cizimi` ile ayrıca sayılır (bolum.gd _kurulum_bak).

## Kendi ağı olmayan kayıtlar (hendek araziyi oyar): ağ aranmaz
const AGSIZ := ["hendek"]


## Boş dizi: her şey yerinde. Dolu: ne gelmediği (satır satır)
static func eksikler(kum: KumSahne, gizli: Array = []) -> Array:
	var out: Array = []
	for k: Variant in kum.eksik_kayitlar:
		out.append("kayıt yok: %s" % k)
	for v: Dictionary in kum.belge.varliklar:
		var kim := "%s (%s)" % [v.get("ad", v["kimlik"]), v["kayit"]]
		var d := kum.varlik_dugum(String(v["kimlik"]))
		if d == null:
			out.append("kurulmadı: " + kim)
			continue
		if AGSIZ.has(String(v["kayit"])):
			continue
		if cizilen(d) == 0:
			out.append("ağı yok: " + kim)
		elif not d.is_visible_in_tree() and not gizli.has(String(v.get("ad", ""))):
			out.append("gizli kalmış: " + kim)
		if String(v["kayit"]) == "tabur" and d.find_children("*", "MultiMeshInstance3D", true, false).is_empty():
			out.append("taburun figürü yok: " + kim)
	if kum.belge.ufuk != "":
		var u := kum.get_node_or_null("Cevre/Ufuk") as Node3D
		if u == null or cizilen(u) == 0:
			out.append("ufuk yok: " + kum.belge.ufuk)
	if kum.cevre.get("zemin") == null and String(kum.zemin_ayari().get("tur", "")) != "yok":
		out.append("zemin yok")
	return out


## Düğümün altındaki dolu ağ sayısı (uzakta kendini gizleyen kişi de sayılır)
static func cizilen(d: Node3D) -> int:
	var say := 0
	for g: Node in d.find_children("*", "GeometryInstance3D", true, false):
		if g is MeshInstance3D and (g as MeshInstance3D).mesh == null:
			continue
		if g is MultiMeshInstance3D and ((g as MultiMeshInstance3D).multimesh == null or (g as MultiMeshInstance3D).multimesh.instance_count == 0):
			continue
		say += 1
	return say


## Taburun o anda çizdiği asker (kamera arkası çizilmez): ayrıntı basamaklarının toplamı
static func tabur_cizimi(d: Node3D) -> int:
	var say := 0
	for g: Node in d.find_children("*", "MultiMeshInstance3D", true, false):
		var m := (g as MultiMeshInstance3D).multimesh
		if m != null and (g as MultiMeshInstance3D).is_visible_in_tree():
			say += m.visible_instance_count if m.visible_instance_count >= 0 else m.instance_count
	return say


## Bakılan yer kameranın görüşünde mi
static func goruste(k: Camera3D, hedef: Vector3) -> bool:
	return k != null and k.is_position_in_frustum(hedef)


## Tek renk (siyah, boş) kare mi: seyrek örneklerin parlaklık farkı yok denecek kadar az
static func kare_bos(r: Image) -> bool:
	if r == null or r.is_empty():
		return true
	var az := 1.0
	var cok := 0.0
	for j in 12:
		for i in 20:
			var p := r.get_pixel(int((i + 0.5) / 20.0 * r.get_width()), int((j + 0.5) / 12.0 * r.get_height())).get_luminance()
			az = minf(az, p)
			cok = maxf(cok, p)
	return cok - az < 0.04
