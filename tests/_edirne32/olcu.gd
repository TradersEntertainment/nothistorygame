extends Node
## G32 Faz 0: Edirne sarayı modellerinin ölçü tablosu (model yerel kutusu, katalog gerçek ölçüsüyle ölçek, sonuç boyutu).
## Koşu: godot --headless --path . res://tests/_edirne32/olcu.tscn

const ADLAR := ["edirne_cinar", "edirne_servi", "edirne_elma_agaci", "edirne_simsir_bordur", "edirne_lale_tarhi",
	"edirne_gul_tarhi", "edirne_asma_cardagi", "edirne_tas_seki", "edirne_fiskiye", "edirne_bakir_sini",
	"edirne_kitaplik", "edirne_yazi_masasi", "edirne_gok_kuresi", "edirne_usturlap_askisi", "edirne_kandillik",
	"edirne_harita_levhasi", "edirne_kursu_mushaf", "edirne_divit_hokka", "edirne_minder", "edirne_sedir_yastikli",
	"edirne_hat_levhasi", "otag_ici_rahle", "otag_ici_buyuk_hali", "otag_ici_hali2", "otag_ici_sedir",
	"edirne_kutuk_tabure", "edirne_yontma_kutugu", "edirne_sopa_demeti", "edirne_ok_sadagi", "esya_nisan_hedefi",
	"otag_ici_mangal", "edirne_avlu_duvari", "edirne_rehine_odalari", "edirne_eski_cami", "edirne_uc_serefeli_insaat",
	"edirne_saray_kapisi", "edirne_edirne_evi"]


func _ready() -> void:
	for ad: String in ADLAR:
		if not GModel.var_mi(ad):
			print("OLCU %s YOK" % ad)
			continue
		var ab := GModel.kutu(ad)
		var h := GModel.gercek_hedef(ad)
		var s := float(h["olcek"])
		var sz := ab.size * s
		var k: Dictionary = GModel.katalog().get(ad, {})
		print("OLCU %s kutu=(%.3f %.3f %.3f) gercek=%s ref=%s olcek=%.4f oyunda=(%.2f x %.2f x %.2f) taban_y=%.3f" % [ad,
			ab.size.x, ab.size.y, ab.size.z, str(k.get("gercek", {})), str(k.get("ref", "")), s, sz.x, sz.y, sz.z, ab.position.y])
	for ad: String in ["esya_kitap", "esya_sehzade_defteri", "esya_acik_kitap_kirmizi"]:
		if not EsyaModel.var_mi(ad):
			print("OLCU_ESYA %s YOK" % ad)
			continue
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for q in EsyaModel._koseler(ad):
			lo = lo.min(q)
			hi = hi.max(q)
		print("OLCU_ESYA %s kutu=%s" % [ad, hi - lo])
	# Modellerin yatay kesitleri: y dilimlerinde (10 cm) kutu genişliği (raf, mangal ağzı, nişan göbeği, usturlap levhası)
	for ad: String in ["edirne_cinar", "edirne_kitaplik", "otag_ici_mangal", "esya_nisan_hedefi", "edirne_usturlap_askisi", "edirne_kandillik",
			"edirne_rehine_odalari", "edirne_yontma_kutugu", "edirne_sopa_demeti", "otag_ici_rahle", "edirne_saray_kapisi"]:
		_kesit(ad)
	print("OLCU BITTI")
	get_tree().quit()


## y dilimlerinde (modelin 20 eşit dilimi) köşe noktalarının x ve z aralığı ve "yukarı bakan yüz" alanı (raf tespiti)
func _kesit(ad: String) -> void:
	if not GModel.var_mi(ad):
		return
	var tmp := Node3D.new()
	add_child(tmp)
	var g := GModel.koy(tmp, ad, Vector3.ZERO, 0.0, {"uyum": "olcek", "olcek": 1.0, "gomme": 0.0})
	var ab := GModel.kutu(ad)
	var n := 20
	var lo: Array = []
	var hi: Array = []
	var ust: Array = []
	for i in n:
		lo.append(Vector3.INF)
		hi.append(-Vector3.INF)
		ust.append(0.0)
	for mi in g.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		var xf := tmp.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform
		for s in m.get_surface_count():
			var arr := m.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx = arr[Mesh.ARRAY_INDEX]
			var ii: PackedInt32Array = idx if idx != null else PackedInt32Array()
			if ii.is_empty():
				for q in v.size():
					ii.append(q)
			for k in range(0, ii.size() - 2, 3):
				var a := xf * v[ii[k]]
				var b := xf * v[ii[k + 1]]
				var c := xf * v[ii[k + 2]]
				var cr := (b - a).cross(c - a)
				var ym := (a.y + b.y + c.y) / 3.0
				var d := clampi(int(ym / ab.size.y * n), 0, n - 1)
				lo[d] = (lo[d] as Vector3).min(a).min(b).min(c)
				hi[d] = (hi[d] as Vector3).max(a).max(b).max(c)
				if cr.normalized().y > 0.9:
					ust[d] = float(ust[d]) + cr.length() * 0.5
	for i in n:
		if lo[i] == Vector3.INF:
			continue
		print("KESIT %s y=%.3f..%.3f x=%.3f..%.3f z=%.3f..%.3f ust_alan=%.4f" % [ad, ab.size.y * i / n,
			ab.size.y * (i + 1) / n, (lo[i] as Vector3).x, (hi[i] as Vector3).x, (lo[i] as Vector3).z,
			(hi[i] as Vector3).z, ust[i]])
	tmp.queue_free()
