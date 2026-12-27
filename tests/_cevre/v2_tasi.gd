extends Node
## AÇIK DÜNYA P7 — v2 şehri iki boş sahne arasında taşınır (kurulum bir kez): süre, düğüm sayısı, bellek, sızıntı.
## bassiz.sh res://tests/_cevre/v2_tasi.tscn [gecis=3] [hafif=1: ön pişirme ve ordugâh/halk yok] [yuru=1]
##   [basla=camp: ordugâh bölgesiyle başla] [tasi=N: sonunda N kez bölge değişimi, IstBaglama.tasi: şehir ↔ ordugâh]
## Her kurulumun özeti C:/oyun/log/v2ozet_<ad>.txt'ye yazılır: sıfırdan kurulanla taşınan karşılaştırılır (diff).
const Emanet := preload("res://scripts/acikdunya/emanet.gd")
var a := {}


func _ready() -> void:
	for s in OS.get_cmdline_user_args():
		if s.contains("="):
			a[s.get_slice("=", 0).trim_prefix("--")] = s.get_slice("=", 1)
	if a.has("hafif"):
		IstSehir.on_pisirme = false
		IstSehir.parcalar_acik = false
	_kos.call_deferred()


func _bilgi(ad: String) -> void:
	print("V2TASI %s nesne=%d vram_mb=%.0f sokak_canli=%s" % [ad, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		_zayif.map(func(w: WeakRef) -> bool: return w.get_ref() != null)])
	print("V2TASI %s ms=%d dugum=%d yetim=%d kaynak=%d bellek_mb=%.0f fizik=%d tepe_mb=%.0f" % [ad, Time.get_ticks_msec(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, PhysicsServer3D.get_process_info(PhysicsServer3D.INFO_ACTIVE_OBJECTS),
		Performance.get_monitor(Performance.MEMORY_STATIC_MAX) / 1048576.0])


var _zayif: Array = []          # kurulan her şehrin sokak kaydı (düşen şehirle birlikte silinmeli)

## Şehir düştükten sonra bellekte kalan: betiklerin genel (static) önbellekleri tek tek boşaltılıp ölçülür
func _sizinti() -> void:
	var ben := func() -> Vector2: return Vector2(Performance.get_monitor(Performance.MEMORY_STATIC), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576.0
	var top := Vector2.ZERO
	var sat: Array = []
	for kl: String in ["res://scripts/world/ist/", "res://scripts/world/", "res://scripts/npc/", "res://scripts/level/"]:
		for ad in DirAccess.get_files_at(kl):
			if not ad.ends_with(".gd") or not ResourceLoader.has_cached(kl + ad):
				continue
			var sc := load(kl + ad) as GDScript
			for l in sc.source_code.split("\n"):
				if not l.begins_with("static var "):
					continue
				var v := l.trim_prefix("static var ").get_slice(":", 0).get_slice("=", 0).strip_edges()
				var d: Variant = sc.get(v)
				var n := 0
				var o: Vector2 = ben.call()
				if d is Dictionary and not (d as Dictionary).is_read_only():
					n = (d as Dictionary).size()
					(d as Dictionary).clear()
				elif d is Array and not (d as Array).is_read_only():
					n = (d as Array).size()
					(d as Array).clear()
				elif d is RefCounted and not d is Script:
					n = 1
					d = null
					sc.set(v, null)
				var f: Vector2 = o - (ben.call() as Vector2)
				if f.x > 1.0 or f.y > 1.0:
					sat.append([f.x, f.y, ad + "." + v, n])
				top += f
	sat.sort_custom(func(x: Array, y: Array) -> bool: return x[0] + x[1] > y[0] + y[1])
	for e: Array in sat.slice(0, 30):
		print("V2TASI SIZINTI bellek_mb=%.1f vram_mb=%.1f %s n=%d" % e)
	print("V2TASI SIZINTI toplam %s kalan %s nesne=%d" % [top, ben.call(), Performance.get_monitor(Performance.OBJECT_COUNT)])


func _sahne(b: String) -> Node3D:
	var n: Node3D = (load("res://tests/_cevre/v2/chapter%s.gd" % b) as GDScript).new()
	n.name = "Bolum" + b
	get_tree().root.add_child(n)
	return n


func _sehir(n: Node3D) -> SiegeField:
	if a.get("basla", "") == "camp":
		return IstBaglama.build(n, "camp", KEEP_CAMP, false, BLEND_CAMP)
	return World1453.build(n, "byz_walls", _keep_hub(), false)


const KEEP_CAMP := [Rect2(CampDay.GRID_X0, CampDay.GRID_Z0, CampDay.GRID_N * CampDay.GRID_STEP, CampDay.GRID_N * CampDay.GRID_STEP)]
const BLEND_CAMP := [Rect2(-38.0, -86.0, 76.0, 120.0)]

func _keep_hub() -> Array:
	var sr := ByzCity.SUR_RECT
	sr.size.x = IstBaglama.SurHub.HUB_IC_X - sr.position.x
	return [sr, ByzCity.saray_rect()]


## Şehrin kıyaslanabilir özeti: her öğenin yeri ve üç katmanının köşe/üçgen sayısı ve kutusu, arazi örnekleri, ordugâh hücreleri
func _ozet(ad: String) -> void:
	var sat: Array = []
	var s := IstSehir.active
	for it: Dictionary in s.items + s.hat_items:
		var o := "%s %s %.3f" % [it.get("id", "?"), (it.get("pos", Vector3.ZERO) as Vector3).snapped(Vector3.ONE * 0.01), float(it.get("yaw", 0.0))]
		for l in 3:
			var d: Variant = (it.get("have", [null, null, null]) as Array)[l]
			if not is_instance_valid(d) and it.has("pre"):
				d = it["pre"][l]
			if not is_instance_valid(d):
				o += " -"
				continue
			var n := 0
			var kose := 0
			var kutu := AABB()
			for c in [d] + (d as Node).find_children("*", "MeshInstance3D", true, false):
				if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
					n += 1
					for si in (c as MeshInstance3D).mesh.get_surface_count():
						kose += (c as MeshInstance3D).mesh.surface_get_array_len(si) if (c as MeshInstance3D).mesh is ArrayMesh else 0
					kutu = kutu.merge((c as MeshInstance3D).mesh.get_aabb())
			o += " L%d[%d %d %s]" % [l, n, kose, kutu.size.snapped(Vector3.ONE * 0.1)]
		sat.append(o)
	sat.sort()
	var ham := 0.0
	for j in 60:
		for i in 60:
			var q := Vector2(-4000.0 + i * 130.0, -3500.0 + j * 130.0)
			ham += IstGeo.h(q.x, q.y)
			if i % 6 == 0 and j % 6 == 0:
				sat.append("h %s %.2f" % [q, IstGeo.h(q.x, q.y)])
	sat.append("h_top %.1f" % ham)
	var od: Node = IstBaglama.kok.find_child("IstOrdugah", true, false)
	if od != null:
		var hs: Array = []
		for hc: Dictionary in od.get("hucreler"):
			var m: Mesh = (hc["mi"] as MeshInstance3D).mesh
			hs.append("ordu %s r=%.2f kose=%d" % [hc["c"], hc["r"], (m as ArrayMesh).surface_get_array_len(0) if m != null and m.get_surface_count() > 0 else 0])
		hs.sort()
		sat.append_array(hs)
	sat.append("dugum %d" % IstBaglama.kok.find_children("*", "", true, false).size())
	var f := FileAccess.open("C:/oyun/log/v2ozet_%s.txt" % ad, FileAccess.WRITE)
	f.store_string("\n".join(sat) + "\n")
	f.close()
	print("V2TASI ozet %s satir=%d" % [ad, sat.size()])


func _tasi(ad: String, bolge: String, keep: Array, blend: Array) -> void:
	var t := Time.get_ticks_msec()
	var f := IstBaglama.tasi(bolge, keep, blend)
	print("V2TASI TASI %s bolge=%s kok=%s sure_ms=%d" % [ad, bolge, f != null, Time.get_ticks_msec() - t])
	_zayif.append(weakref(IstSehir.sokak))
	if a.has("ozet"):
		_ozet(ad)
	await _bekle(30)
	_bilgi(ad)


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _kos() -> void:
	# makinenin o anki hızı: sabit iş (boşta ~100 ms)
	var k0 := Time.get_ticks_usec()
	var x := 0.0
	for i in 2000000:
		x += sqrt(float(i))
	print("V2TASI kalibre_ms=%.0f" % ((Time.get_ticks_usec() - k0) / 1000.0))
	_bilgi("bos")
	var s := _sahne("23")
	var t := Time.get_ticks_msec()
	var f := _sehir(s)
	print("V2TASI kurulum_ms=%d bolum=%s aktif=%s" % [Time.get_ticks_msec() - t, IstBaglama.sahne_bolumu(), IstBaglama.aktif_bolge])
	_zayif.append(weakref(IstSehir.sokak))
	if a.has("ozet"):
		_ozet("ilk_" + IstBaglama.aktif_bolge + String(a.get("ek", "")))
	await _bekle(30)
	_bilgi("kuruldu")
	await get_tree().create_timer(3.0).timeout
	_bilgi("oturdu")
	var n0 := f.find_children("*", "", true, false).size()
	var h0 := IstGeo.h(IstBaglama.xf.origin.x + 80.0, IstBaglama.xf.origin.z)
	for i in int(a.get("gecis", "3")):
		var b := "24" if i % 2 == 0 else "23"
		t = Time.get_ticks_usec()
		var ok := Emanet.tut(s)
		var t1 := Time.get_ticks_usec()
		s.queue_free()
		await _bekle(2)
		var ara := IstBaglama.aktif_bolge
		s = _sahne(b)
		var t2 := Time.get_ticks_usec()
		var f2 := _sehir(s)
		var t3 := Time.get_ticks_usec()
		await get_tree().process_frame
		var t4 := Time.get_ticks_usec()
		print("V2TASI tur%d tut=%s cikis_ms=%.1f giris_ms=%.1f ilk_kare_ms=%.1f ayni_kok=%s bolum=%s ara=%s dugum=%d/%d h_ayni=%s dil=%s" % [i, ok, (t1 - t) / 1000.0, (t3 - t2) / 1000.0,
			(t4 - t3) / 1000.0, f2 == f, IstBaglama.sahne_bolumu(), ara, f2.find_children("*", "", true, false).size(), n0,
			is_equal_approx(h0, IstGeo.h(IstBaglama.xf.origin.x + 80.0, IstBaglama.xf.origin.z)), load("res://scripts/world/ist/gorsel_dil.gd").aktif != null])
		await get_tree().create_timer(2.5).timeout
		_bilgi("tur%d" % i)
	if a.has("yuru"):
		await _yuru(s)
	if a.has("tasi"):
		for i in int(a["tasi"]):
			if IstBaglama.aktif_bolge == "camp":
				await _tasi("ordugah_hub", "byz_walls", _keep_hub(), [])
			else:
				await _tasi("hub_ordugah", "camp", KEEP_CAMP, BLEND_CAMP)
	# kimse almazsa: temizlik ve sızıntı
	Emanet.tut(s)
	s.queue_free()
	await _bekle(2)
	Emanet.birak()
	await _bekle(4)
	print("V2TASI birakildi aktif='%s' harita=%s duz=%d" % [IstBaglama.aktif_bolge, MapView.v2, IstGeo._duz.size()])
	_bilgi("birakildi")
	if a.has("sizinti") or a.has("tasi"):
		_sizinti()
	print("V2TASI BITTI")
	get_tree().quit()


func _yuru(s: Node3D) -> void:
	var p := Player.new()
	s.add_child(p)
	p.frozen = false
	await _bekle(5)
	var kok: SiegeField = IstBaglama.kok
	# 1) kıyıda karada dur, sonra suya düş
	var su := Vector3.INF
	for r in range(0, 4000, 20):
		var q := IstBaglama.xf.origin + Vector3(cos(r * 0.01), 0, sin(r * 0.01)) * float(r)
		if IstGeo.su(q.x, q.z) and IstGeo.h(q.x, q.z) < -2.0:
			su = q
			break
	for d: Array in [["su_uzak", Vector3(su.x, 1.0, su.z)], ["zemin_alti", IstBaglama.xf.origin + Vector3(300.0, -40.0, 0.0)]]:
		p.global_position = kok.to_global(d[1])
		p.velocity = Vector3.ZERO
		var t := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < 6000:
			await get_tree().physics_frame
		var v := kok.to_local(p.global_position)
		print("V2TASI yuru %s %s -> %s su=%s h=%.2f yerde=%s" % [d[0], (d[1] as Vector3).snapped(Vector3.ONE * 0.1), v.snapped(Vector3.ONE * 0.1), IstGeo.su(v.x, v.z), IstGeo.h(v.x, v.z), p.is_on_floor()])
