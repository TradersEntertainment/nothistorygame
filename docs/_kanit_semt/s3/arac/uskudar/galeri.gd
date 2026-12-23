extends RefCounted
## Kit denemesi: parçalar düz yerde (v2 x 1130…, z −600) yan yana.
const SIRA := [
	["koy_ahir", "koy_ahsap", "koy_bagevi", "koy_balikci", "koy_kerpic", "koy_osmanli", "koy_samanlik"],
	["su_kuyu_a", "su_kuyu_b", "su_kuyu_c", "bostan_kuyu", "su_yalak_a", "su_yalak_b", "avlu_ip34_a", "bag_dalcit30", "kiyi_ag_yigin", "kiyi_agsehpa46_a", "koy_agsirik", "kiyi_balik_sergi28", "bostan_gubre"],
	["kayik_govde_0", "kayik_govde_1", "kayik_govde_2", "kayik_1", "kayik_2", "sal_0", "kopru_fici_0", "esya_araba_a", "esya_araba_el", "esya_cuval_a", "esya_cuval_b", "esya_cuval_c", "esya_sepet_a", "esya_kufe", "esya_testi_a", "esya_teker_dik", "koy_esya_horoz", "koy_esya_tavuk_a", "koy_esya_tavuk_b", "koy_esya_tekne", "koy_esya_kumes"],
	["ev_13_sira", "ev_49_firin", "ev_31_dukkan"]]


static func kur(ana: Node3D, S3: GDScript) -> void:
	var K: GDScript = S3.k()
	var z := -600.0
	for s: Array in SIRA:
		var x := 1120.0
		for ad: String in s:
			var m: Mesh = K.ag(ad, 0)
			if m == null:
				print("GALERI YOK ", ad)
				continue
			var ab := m.get_aabb()
			x += maxf(ab.size.x * 0.5, 0.6)
			var mi: MultiMeshInstance3D = S3.coklu(ana, "g_" + ad, m, [Transform3D(Basis.IDENTITY, Vector3(x - ab.get_center().x, IstGeo.h(x, z) + 0.05, z))], [], [Color(0.5, 0, 0, 0)], 0.0, 0.0, true)
			mi.set_meta("birlik_yok", true)
			x += maxf(ab.size.x * 0.5, 0.6) + 1.2
			var t := 0
			for i in m.get_surface_count():
				t += m.surface_get_array_index_len(i) / 3
			for i in m.get_surface_count():
				print("  YUZEY %s bicim=%d malzeme=%s" % [ad, m.surface_get_format(i), m.surface_get_material(i).get_instance_id()])
			print("GALERI %s x=%.1f z=%.1f aabb=%s…%s ucgen=%d yuzey=%d" % [ad, x, z, ab.position.snapped(Vector3.ONE * 0.01), ab.end.snapped(Vector3.ONE * 0.01), t, m.get_surface_count()])
		z += 22.0
