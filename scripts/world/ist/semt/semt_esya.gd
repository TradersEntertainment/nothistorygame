extends RefCounted
## Açık semtte sokak eşyasının kit karşılığı (şehir dalgası, yazan S1). class_name YOK. Yer, sayı ve dönüş ayrinti_sokak.gd'nindir;
## burada yalnız "hangi parça" ve hücre ağı. Profilin "esya" satırı eski adları, kit parça adını ve "yok"u (boş bırak) kabul eder.
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const Profil := preload("res://scripts/world/ist/semt/semt_profil.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const Yol := preload("res://scripts/world/ist/semt/semt_yol.gd")

## Eski tür → parçalar. Boş dizi: kitte karşılığı yok, açık semtte konmaz (iki görsel dil yan yana durmasın)
const ESLEME := {
	"amfora": ["esya_amfora_a", "esya_amfora_b"], "sarap_fici": ["esya_amfora_a"], "pithos": ["esya_kup_dik"], "fici": ["esya_kup_dik", "esya_kufe"],
	"fici_toprak": ["esya_kufe"], "su_kovasi": ["esya_testi_b"], "sepet": ["esya_sepet_a", "esya_sepet_b", "esya_kufe"], "gabyon": ["esya_kufe"],
	"cuval": ["esya_cuval_a", "esya_cuval_b", "esya_cuval_c"], "cuval_yigini": ["esya_cuval_a", "esya_cuval_c"], "yun_balyasi": ["esya_cuval_b", "esya_cuval_a"],
	"yelken_bezi": ["esya_cuval_c"], "kumas_topu": ["esya_sandik"], "sandik": ["esya_sandik", "esya_kasa_a"], "sandik_yigini": ["esya_sandik"], "ok_sandigi": ["esya_sandik"],
	"balik_kasasi": ["esya_kasa_a"], "testi": ["esya_testi_a", "esya_testi_b"], "saksi": ["esya_saksi_a", "esya_saksi_b", "esya_saksi_c"],
	"tabure": ["esya_tabure_a", "esya_tabure_b"], "tas_oturak": ["esya_tabure_a"], "kedi": ["esya_kedi_a", "esya_kedi_b"], "tavuk": ["koy_esya_tavuk_a", "koy_esya_tavuk_b", "koy_esya_horoz"],
	"el_arabasi": ["esya_araba_el"], "kagni": ["esya_araba_a"], "kase_tezgahi": ["carsi_tezgah20_c"], "tezgah": ["carsi_tezgah20_a", "carsi_tezgah20_b", "carsi_tezgah20_c", "carsi_tezgah20_d"],
	"tezgah_kepengi": ["carsi_tezgah20_d"], "terazi": ["esya_masa_kaba"], "mum_sehpasi": ["esya_tabure_b"], "masa": ["esya_masa_kaba"], "bank": ["esya_bank_kalas"],
	"odun_yigini": ["esya_kutuk_a"], "kutuk_kutugu": ["esya_kutuk_a"], "kutuk": ["esya_kutuk_a"], "tahta_yigini": ["esya_tahta_b"], "saman_balyasi": ["esya_cali_a", "esya_cali_b"],
	"ot_demeti": ["esya_cali_a"], "ari_kovani": ["dini_kovan"], "yalak": ["su_yalak_a", "su_yalak_b"], "tas_havuz": ["su_yalak_a"], "tas_yigini": ["esya_dokuntu_a", "esya_dokuntu_b"],
	"tugla_yigini": ["esya_dokuntu_b"], "gulle_yigini": ["esya_dokuntu_a"], "gulle": ["esya_tas_f"], "toprak_yigini": ["bostan_gubre"], "harc_teknesi": ["koy_esya_tekne"], "balik_agi": ["kiyi_ag_yigin"],
	"halat_rulo": ["kiyi_ag_yigin"], "balik_kurutma": ["kiyi_balik_sergi28"], "mizraklik": ["zanaat_silah_sehpasi"], "mangal": ["esya_mesale_ayak"],
	"camasir_ipi": ["avlu_ip34_a"], "hacli_tas": ["dini_mezar_b", "dini_mezar_c"], "lahit": ["dini_lahit_a", "dini_lahit_b"], "ikona_nisi": ["dini_ikon_nisi"],
	"mermer_parca": ["esya_temel_c"], "yikik_duvar": ["esya_temel_a", "esya_temel_b"],
}
const SIGMA := 1.5                      # parçanın tabanı eski öğeninkinden en çok bu kadar büyük; fazlası küçültülür (sokağa taşmasın)

static var _boylar := {}


static func acik(p: Vector2) -> bool:
	return Bayrak.var_mi() and not Profil.yerde(p.x, p.y).is_empty() and Kit.var_mi("esya_sandik")


static func gecerli(ad: String) -> bool:
	return ad == "yok" or Kit.var_mi(ad)


static func boy(ad: String) -> Vector3:
	var e := Kit.ek(ad)
	return Vector3(e["ust"][0] - e["alt"][0], e["ust"][1] - e["alt"][1], e["ust"][2] - e["alt"][2]) if e.has("alt") else Vector3(0.6, 0.6, 0.6)


## Hücrenin listesi: [[öğe, xf, eski boy]] → [[parça, xf]]; kit dışı kalanlar [eski] dizisine düşer
static func ayir(liste: Array, boyu: Callable, eski: Array) -> Array:
	var o: Array = []
	for e: Array in liste:
		var id := String(e[0])
		var xf: Transform3D = e[1]
		var p := Vector2(xf.origin.x, xf.origin.z)
		if not acik(p):
			eski.append(e)
			continue
		var ps: Array = [id] if Kit.var_mi(id) else (ESLEME.get(id, []) as Array).filter(func(a: String) -> bool: return Kit.var_mi(a))
		if ps.is_empty():
			continue
		var h := posmod(hash(Vector2i(roundi(p.x * 10.0), roundi(p.y * 10.0))), 9973)
		var ad: String = ps[h % ps.size()]
		var b := boy(ad)
		var ol := 0.94 + 0.12 * float(h % 101) / 100.0
		if ad != id:
			var eb: Vector3 = boyu.call(id)
			ol *= clampf(SIGMA * maxf(maxf(eb.x, eb.z), 0.35) / maxf(b.x, b.z), 0.55, 1.0)
		var yx := Transform3D(xf.basis.rotated(Vector3.UP, 0.25 * (float(h % 37) / 18.0 - 1.0)).scaled(Vector3.ONE * ol), xf.origin)
		# yamaçta: en alçak köşeye oturur; dört köşe arası 0,35 m'den çoksa konmaz (düz tabanlı eşya havada kalırdı)
		var alt := INF
		var ust := -INF
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var w := yx * Vector3(q.x * b.x * 0.5, 0.0, q.y * b.z * 0.5)
			var wy := _zemin(w.x, w.z)
			alt = minf(alt, wy)
			ust = maxf(ust, wy)
		if ust - alt > 0.35:
			continue
		yx.origin.y = alt
		o.append([ad, yx])
	return o


static func _zemin(x: float, z: float) -> float:
	if IstMahalleDoku.aktif != null and is_instance_valid(IstMahalleDoku.aktif):
		return IstMahalleDoku.aktif._zy(x, z)
	return IstGeo.h(x, z)


## Birleşik hücre ağları: k0 [orta] m'ye dek, k1 [uzak] m'ye dek. Yalnız ist3d ailesi (aynı köşe biçimi)
static func kur(host: Node3D, l: Array, cen: Vector3, orta: float, uzak: float) -> void:
	for k in 2:
		var top := {}                                       # malzeme → dizi
		for e: Array in l:
			var d := Yol._dizi_al(e[0], k)
			if d.is_empty():
				continue
			var mt := Kit.ag(e[0], k).surface_get_material(0)
			if not top.has(mt):
				var y := []
				y.resize(Mesh.ARRAY_MAX)
				for i in Mesh.ARRAY_MAX:
					if d[i] != null:
						y[i] = d[i].duplicate()
						y[i].clear()
				top[mt] = y
			var t: Array = top[mt]
			var xf: Transform3D = e[1]
			var nb := Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO)
			xf.origin -= cen
			for i in Mesh.ARRAY_MAX:
				if t[i] == null or d[i] == null:
					continue
				if i == Mesh.ARRAY_VERTEX:
					t[i].append_array(xf * (d[i] as PackedVector3Array))
				elif i == Mesh.ARRAY_NORMAL:
					var nn: PackedVector3Array = nb * (d[i] as PackedVector3Array)
					t[i].append_array(nn)
				else:
					t[i].append_array(d[i])
		for mt: Material in top:
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, top[mt], [], {}, Yol._bicim)
			am.surface_set_material(0, mt)
			var mi := MeshInstance3D.new()
			mi.mesh = am
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if k == 0:
				mi.visibility_range_end = orta
				mi.visibility_range_end_margin = 4.0
			else:
				mi.visibility_range_begin = orta
				mi.visibility_range_begin_margin = 4.0
				mi.visibility_range_end = uzak
				mi.visibility_range_end_margin = 8.0
			for a: String in ["no_walk", "soft", "no_bake", "birlik_yok"]:
				mi.set_meta(a, true)
			host.add_child(mi)
