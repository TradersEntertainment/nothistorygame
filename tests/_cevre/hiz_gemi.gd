extends Node
## Gemi yerleşimleri: hesaplanan ile diskten okunan aynı mı, süreleri. Ordugâh hayvanlarının ağı eski yolla aynı mı. Gün akışı betiği
## yalnız kuruluyken mi yüklü görünüyor. Koşu: bassiz.sh res://tests/_cevre/hiz_gemi.tscn

const FILO := ["zincir", "halic_iskele", "galata", "cifte_sutunlar", "bogaz_agzi", "balikci", "marmara", "rihtim"]

func _ready() -> void:
	IstGeo.h_ham(0, 0)
	# imza "okundu" görünsün, önbellek boş sayılmasın: birinci yol diske bakmadan hesaplar
	IstGemiler._plan_onbellek = {"sinama": []}
	IstGemiler._plan_imza = IstSokak.onbellek_imza(IstGemiler.PLAN_BETIK + [IstGeo.OX, IstGeo.OZ, IstGeo.S, IstGeo.kiyi_yumusat])
	var iz: Array = []
	for yol in 2:
		var t0 := Time.get_ticks_usec()
		var en := 0
		if yol == 1:
			IstGemiler._plan_imza = ""
			IstGemiler._plan_oku()
			print("GEMI oku ms=%.1f kayit=%d" % [(Time.get_ticks_usec() - t0) / 1000.0, IstGemiler._plan_onbellek.size()])
		var l: Array = []
		for ad: String in FILO:
			var t := Time.get_ticks_usec()
			l.append(IstGemiler.plan(ad))
			en = maxi(en, Time.get_ticks_usec() - t)
		iz.append(var_to_bytes(l).hex_encode().md5_text())
		print("GEMI yol=%s ms=%.1f en uzun=%.1f gemi=%d" % ["hesap" if yol == 0 else "disk", (Time.get_ticks_usec() - t0) / 1000.0, en / 1000.0, l.map(func(a: Array) -> int: return a.size()).reduce(func(a: int, b: int) -> int: return a + b)])
		if yol == 0:
			print("GEMI hesaplanan=%d" % (IstGemiler._plan_onbellek.size() - 1))
			IstGemiler._plan_onbellek.erase("sinama")
			IstGemiler.plan_yaz()
			IstSokak.onbellek_bekle()
			IstGemiler._plan_onbellek = {}
	print("GEMI bitti ayni=%s hata=%d" % [iz[0] == iz[1], 0 if iz[0] == iz[1] else 1])
	_hayvanlar()
	const GUN := "res://scripts/acikdunya/gun_akisi.gd"
	var once := ResourceLoader.has_cached(GUN)
	var n: Node = (load(GUN) as GDScript).new()
	print("GUN kurulmadan yuklu=%s, kurulunca yuklu=%s" % [once, ResourceLoader.has_cached(GUN)])
	n.free()
	print("HIZGEMI bitti")
	get_tree().quit()


func _hayvanlar() -> void:
	const K := preload("res://scripts/world/ist/ordugah_kit.gd")
	const CK := preload("res://scripts/world/ist/canli_kit.gd")
	var hata := 0
	for desen: String in ["wood", "", "rubble"]:
		var b := K.Bld.new(desen)
		var es := [CK.Acc.new(), CK.Acc.new()]
		for i in 6:
			var p := Vector3(i * 1.7 - 3.0, 0.1 * i, i * 0.6)
			var opt := {"renk": Color("6e5238").lerp(Color("a08462"), i / 6.0), "poz": "dur" if i % 2 else "otla", "tohum": i}
			CK.bld_ekle(b, "okuz", p, 37.0 * i, opt)
			var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(37.0 * i)), p)
			for L in 2:
				var o: CK.Acc = CK.birikim_ob("okuz", L, opt)
				var nb := xf.basis.inverse().transposed()
				for j in o.v.size():
					es[L].v.append(xf * o.v[j])
					es[L].n.append((nb * o.n[j]).normalized())
					es[L].c.append(o.c[j])
		var h := Node3D.new()
		var mi := b.done(h, "sinama")
		if desen != "wood":
			print("HAYVAN desen='%s' ag=%s" % [desen, mi != null and mi.mesh.get_surface_count() == 1])
			continue
		for L in 2:
			var c := h.find_child("Canli_l%d" % L, true, false) as MeshInstance3D
			var ayni: bool = c != null and var_to_bytes(c.mesh.surface_get_arrays(0)) == var_to_bytes((es[L] as CK.Acc).mesh().surface_get_arrays(0))
			hata += 0 if ayni else 1
			print("HAYVAN lod=%d ucgen=%d ayni=%s" % [L, es[L].v.size() / 3, ayni])
		h.free()
	print("HAYVAN bitti hata=%d" % hata)
