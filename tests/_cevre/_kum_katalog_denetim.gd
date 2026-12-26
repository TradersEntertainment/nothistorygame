extends Node3D
## KUMKATALOG: her katalog kaydı düz zeminde tek başına kurulur ve denetlenir:
##  - havada/gömük: en alçak köşe (gerçek köşe konumlarından) zeminden ±2 cm (bilinçli gömme kayıtta: -gomme);
##  - gövde tabanı zeminde: zemin izi büyük çarpışma şekillerinin (en büyüğün ≥ %50'si) en alçak tabanı y ∈ [-0,15, +0,05]
##    (görsel ne kadar gömülürse gömülsün gövde havada kalmaz; kule evin gömülen merdiven ayağı gibi bilinçli gömmeler
##    bununla sınanır: gömülen küçük şekil ölçüte girmez);
##  - çarpışma var ve görsel kutuyla uyumu (kesişim / birleşim hacmi) ≥ %70; bilinçli fark kayıtta (carpisma_not);
##  - üçgen, çizim, kurma süresi (bütçe aşımı satırı: üçgen > 60 bin ya da kurma > 50 ms; ikinci kurulumdan);
##  - aynı tohum iki kez → aynı karma.
## Çıktı: varlık başına "KUMKATALOG kayit=..." satırı + "KUMKATALOG PASS/FAIL".
##   godot --headless --path . res://tests/_kum/katalog_denetim.tscn

const ESIK_CM := 0.02
const UYUM := 0.70


func _ready() -> void:
	var g := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	g.add_child(cs)
	add_child(g)
	_calis.call_deferred()


func _calis() -> void:
	var ok := true
	var n := 0
	var modullu := 0
	for k: Dictionary in KumKatalog.kayitlar():
		var kim := String(k["kimlik"])
		if String(k.get("modul", "")) != "":      # çizgi, canlı, ateş, su, ham model: tests/_cevre/kum_saha.gd hepsini kendi ölçüsüyle dener
			modullu += 1
			continue
		n += 1
		var a := KumKatalog.kur(self, kim, {}, 7)
		if a == null:
			print("KUMKATALOG kayit=%s FAIL kurulamadi" % kim)
			ok = false
			continue
		var ilk_ms := float(a.get_meta("kum_kurma_ms"))
		await get_tree().process_frame
		await get_tree().process_frame
		var alt := _en_alcak(a)
		var gomme := float((k["yerlesme"] as Dictionary).get("gomme", 0.0))
		var gab := KumKatalog.gorsel_aabb(a)
		var cab := KumKatalog.carpisma_aabb(a)
		var uyum := _iou(gab, cab)
		var taban := _govde_tabani(a)
		var ucg := KumKatalog.ucgen(a)
		var ciz := KumKatalog.cizim(a)
		var k1 := KumKatalog.karma(a)
		a.free()
		# İkinci kurulum: süre (önbellekli; ilk pişirme ayrı yazılır) ve karma
		var b := KumKatalog.kur(self, kim, {}, 7)
		var ms := float(b.get_meta("kum_kurma_ms"))
		await get_tree().process_frame
		var k2 := KumKatalog.karma(b)
		b.free()
		var notlar: Array = []
		var havada := absf(alt + gomme) > ESIK_CM
		if havada:
			notlar.append("havada_gomuk alt=%.3f beklenen=%.3f" % [alt, -gomme])
		var carp_yok := cab.size == Vector3.ZERO
		var taban_kotu := not carp_yok and (taban > 0.05 or taban < -0.15)
		if taban_kotu:
			notlar.append("govde_tabani=%.3f" % taban)
		if carp_yok:
			notlar.append("carpisma_yok")
		var bilincli := String(k.get("carpisma_not", "")) != ""
		if uyum < UYUM and not bilincli:
			notlar.append("uyum_dusuk")
		if k1 != k2:
			notlar.append("karma_farkli")
		var basarisiz := havada or carp_yok or taban_kotu or (uyum < UYUM and not bilincli) or k1 != k2
		if basarisiz:
			ok = false
		print("KUMKATALOG kayit=%s %s alt=%.3f gomme=%.2f taban=%.3f gorsel=%s carpisma=%s uyum=%.2f%s ucgen=%d cizim=%d kurma_ms=%.1f ilk_ms=%.1f karma=%s %s" % [
			kim, "FAIL" if basarisiz else "ok", alt, gomme, taban, _bs(gab.size), _bs(cab.size), uyum, " (bilincli)" if bilincli and uyum < UYUM else "",
			ucg, ciz, ms, ilk_ms, k1.substr(0, 8), " ".join(notlar)])
		if ucg > 60000 or ms > 50.0:
			print("KUMKATALOG BUTCE_ASIMI kayit=%s ucgen=%d kurma_ms=%.1f" % [kim, ucg, ms])
	if n != 15:
		ok = false
		print("KUMKATALOG kayit_sayisi=%d (15 bekleniyordu)" % n)
	print("KUMKATALOG %s kayit=%d modullu=%d (kum_saha dener)" % ["PASS" if ok else "FAIL", n, modullu])
	get_tree().quit(0 if ok else 1)


func _bs(v: Vector3) -> String:
	return "%.2fx%.2fx%.2f" % [v.x, v.y, v.z]


## Gerçek köşelerden en alçak dünya y'si (yardımcılar, gizliler ve Area3D hariç)
func _en_alcak(kok: Node3D) -> float:
	var en := INF
	for n in kok.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or KumKatalog._yardimci_mi(mi, kok):
			continue
		# G30: derili ağ (HayvanModel) o anki kemik pozundan (bağ pozu iskelet kaymasını bilmez)
		if mi.skin != null:
			for v in HayvanModel.derili_koseler(mi):
				en = minf(en, v.y)
			continue
		var xf := mi.global_transform
		for i in mi.mesh.get_surface_count():
			var vs: PackedVector3Array = mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for v in vs:
				en = minf(en, (xf * v).y)
	return en


## Zemin izi en büyük şekillerin (en büyüğün ≥ %50'si) en alçak tabanı (kök uzayında)
func _govde_tabani(kok: Node3D) -> float:
	var kutular: Array = []
	var en_iz := 0.0
	for n in kok.find_children("*", "CollisionShape3D", true, false):
		var cs := n as CollisionShape3D
		if cs.shape == null or not (cs.get_parent() is StaticBody3D) or KumKatalog._yardimci_mi(cs, kok):
			continue
		var b := KumKatalog._goreli(cs, kok, true) * KumKatalog._sekil_aabb(cs.shape)
		kutular.append(b)
		en_iz = maxf(en_iz, b.size.x * b.size.z)
	var t := INF
	for b: AABB in kutular:
		if b.size.x * b.size.z >= en_iz * 0.5:
			t = minf(t, b.position.y)
	return t


func _iou(a: AABB, b: AABB) -> float:
	var i := a.intersection(b)
	var vi := i.get_volume() if i.size.x > 0 and i.size.y > 0 and i.size.z > 0 else 0.0
	var u := a.get_volume() + b.get_volume() - vi
	return vi / u if u > 0.0 else 0.0
