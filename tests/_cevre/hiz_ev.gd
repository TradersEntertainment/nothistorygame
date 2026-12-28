extends Node3D
## Ev ağlarının disk kaydı: her ev tipinin her katmanı diske yazılabiliyor mu, okunan taze kurulanla bit bit aynı mı (köşeler, uzaklık ağları, malzeme değerleri).
## UZUN=1 bash arac/bassiz.sh res://tests/_cevre/hiz_ev.tscn
const EV := ["20|ambar", "37|ambar", "60|c_ayak", "2128630|c_dmerd0", "1327730|c_dmerdL", "89|c_kalas", "30|c_kule", "926732|c_merd", "10|demirci", "12|demirci", "10|dukkan", "12|dukkan", "80|han", "10|harap", "12|harap",
	"79|konak", "81|konak", "11|kule", "16|kule", "70|kulube", "72|kulube", "25|latin", "27|latin", "10|sira", "11|sira", "12|sira", "27|sira~dam", "48|sira~dam", "10|teras", "12|teras"]

func _ready() -> void:
	_kos.call_deferred()


func _kos() -> void:
	IstSehir.v2 = true
	var hata := 0
	var say := 0
	var kur_us := 0
	var oku_us := 0
	for e: String in EV:
		var v := int(e.get_slice("|", 0))
		var tip := e.get_slice("|", 1)
		for lod in 3:
			var t := Time.get_ticks_usec()
			var n := IstEvler._mesh_kur(v, tip, lod, false)
			kur_us += Time.get_ticks_usec() - t
			var m := n.mesh
			n.free()
			if m == null or m.get_surface_count() == 0:
				continue
			var once := _ozet(m)
			var y := int(IstEvler.ob_say.get("yazilmaz", 0))
			IstEvler._ob_mesh_yaz(v, tip, lod, m)
			IstSokak.onbellek_bekle()
			if int(IstEvler.ob_say.get("yazilmaz", 0)) > y:
				var ne := ""
				for i in m.get_surface_count():
					var bm := m.surface_get_material(i) as BaseMaterial3D
					var t0: Texture2D = bm.albedo_texture if bm else null
					ne += "\n    %d %s ad=%s boy=%s uclu=%s ölçek=%s meta=%s pürüz=%s kabartma=%s" % [i, m.surface_get_material(i), t0.resource_path if t0 else "", t0.get_size() if t0 else Vector2.ZERO,
						bm.uv1_triplanar if bm else "", bm.uv1_scale if bm else "", bm.get_meta_list() if bm else "", bm.roughness if bm else "", bm.normal_enabled if bm else ""]
				print("HIZEV YAZILMADI %s lod%d%s" % [e, lod, ne])
				hata += 1
				continue
			t = Time.get_ticks_usec()
			var o := IstEvler._ob_mesh_oku(v, tip, lod)
			oku_us += Time.get_ticks_usec() - t
			var son := _ozet(o) if o != null else []
			say += 1
			if son != once:
				var ne := "okunamadı"
				for i in mini(son.size(), once.size()):
					if son[i] != once[i]:
						ne = "yüzey %d: %s / %s" % [i / 2, "köşeler" if i % 2 == 0 else str(once[i]).substr(0, 900), "" if i % 2 == 0 else str(son[i]).substr(0, 900)]
						break
				print("HIZEV FARK %s lod%d %s" % [e, lod, ne])
				hata += 1 if lod != 1 else 0
	print("HIZEV bitti ağ=%d kur_ms=%d oku_ms=%d hata=%d" % [say, kur_us / 1000, oku_us / 1000, hata])
	get_tree().quit()


func _ozet(m: Mesh) -> Array:
	var r := []
	for y: Dictionary in m.get("_surfaces"):
		var d := y.duplicate()
		d.erase("material")
		r.append(var_to_bytes(d))
		r.append(_mal(y["material"]))
	return r


func _mal(m: Material) -> String:
	if m == null:
		return ""
	var l := [m.get_class()]
	for q: Dictionary in m.get_property_list():
		if int(q["usage"]) & PROPERTY_USAGE_STORAGE and not String(q["name"]).begins_with("resource_"):
			l.append("%s=%s" % [q["name"], m.get(q["name"])])
	return str(l)
