extends RefCounted
## class_name YOK (preload ile). Urban'ın dev topunun MEVZİSİ, Blender'da kodla modellendi (docs/_ajan/blender/batarya): zemin, kalas döşeme,
## örme sepetler, toprak set, siperlik ve kaldırma düzeni, barut deposu, gülleler, geri çit, meşaleler; ayrıca uzak düzey ve komşu bataryalar.
## Yalnız GÖRÜNÜŞ: çarpışma kutuları ve düğüm sözleşmesi (Carriage, Pivot, Pivot/Muzzle, Screen) land_walls.gd'de durur.
## Aynı atlası kullanan parçalar yüklenirken tek ağa birleşir (atlas başına tek çizim). Yerleşim: batarya_yer.gd (Blender betiği yazar;
## yer gölgesi aynı listeden pişti, elle değiştirme). Topun kökü ateşte 77 cm geri kayar, mevzi kaymaz: kap kökten bağımsızdır.
const ISIK := preload("res://scripts/world/ist/dis_isik.gd")
const TAS := preload("res://scripts/world/ist/tas_kit.gd")
const YER := preload("res://scripts/world/ist/batarya_yer.gd")
const YOL := "res://assets/models/g/batarya/"
const YAZI := "res://assets/fonts/firca_tahta.ttf"      # tahtanın fırça yazısı (firca_yazi.py)
const UZAK := 78.0                   # m: bundan ötede uzak düzey
const MENTESE := Vector3(0, 4.3, -6.5)
const MAKARA := Vector3(4.25, 5.825, -7.854)        # halatın ön makaradan ayrıldığı nokta (sağ)
const HALKA := Vector3(3.50, -3.72, -0.150)         # siperlik yerelinde kaldırma halkası (sağ)
const BOCURGAT := Vector3(4.25, 1.16, -6.03)
const TAMBUR_R := 0.104
const HALAT_N := 6                   # hareketli halatın parça sayısı (yan başına; her parça ~0,5–0,9 m, doku uzamasın)
const YER_ALAN := Vector4(-17.0, -15.0, 34.0, 34.0)
const YER_ORTA := Vector4(-9.0, -7.6, 20.0, 20.0)      # kareye giren orta bölge: iz haritası burada 6,5 mm/px (batarya_zemin.py ORTA)
const YER_DOKU := ["katman", "katman_n", "maske", "iz", "iz_d", "boya", "alan"]
static var _mal := {}
static var _ag := {}
static var _yer_kod := {}


static func var_mi() -> bool:
	return OS.get_environment("BATARYA0") != "1" and ResourceLoader.exists(YOL + "bat_iskele.glb") and ResourceLoader.exists(YOL + "bat_yer.glb") and ResourceLoader.exists(YOL + "bat_sepet.glb") and ResourceLoader.exists(YOL + "bat_sepet_renk.webp")


## Mevzinin ışık türevi: gölgede kalan yüz tek ton durmasın. Açık gök tarafına (güneşin tersi, arka sol) bakan yüz aydınlık, öbürü loş;
## dibe güneşli toprağın sıcak sekmesi vurur, yukarı çıktıkça söner. Yalnız gündüz ve akşam; ortalaması değişmez.
const LEKE := 0.50            # gölgede güneşin kısılan payı. 0,77 (1:2,5) ve 1,0 (1:4,5) iki kör gözde de ovayı çamurlaştırdı, sura kaçırdı (tur 12)
const KOD_BULUT := """
uniform vec2 merkez = vec2(0.0);          // topun kökü (dünya x, z)
uniform float leke_g = 0.77;
varying float bulut_l;
// Geniş, yumuşak kenarlı bulut gölgesi (0 güneş, 1 gölge), topun köküne göre metre: top ile topçular ışık adasında, ön toprak, sağ
// sepetler ve orta ova gölgede; surda bir kule ve çevresi, solda ordugâh güneşte. Uzaktaki kenarlar saniyede 0,2 m'yi geçmeden kayar
float leke_pay(vec2 q) {
	float w = sin(q.x * 0.13 + 1.7) * sin(q.y * 0.17 + 0.6) * 1.6 + sin(q.x * 0.31 + q.y * 0.23) * 0.7;
	float a = max(smoothstep(4.6, 9.8, q.x * 0.55 + q.y * 0.83 + w * 0.25), smoothstep(7.8, 13.0, q.x + q.y * 0.2 + w * 0.4));      // ön toprak, sağ sepetler
	a = max(a, max(smoothstep(9.2, 15.5, -q.x + w * 0.5), smoothstep(8.5, 15.0, -q.y + w * 0.4)));                                      // sol sepetler, siperliğin ötesi
	float ka = sin(TIME * 0.018) * 9.0, w2 = w * 2.6;
	float ord = smoothstep(-30.0, -52.0, q.x + w2 + ka);
	float yol_ = (1.0 - smoothstep(6.0, 20.0, abs(q.y + 66.0 + q.x * 0.22 + w2))) * smoothstep(-30.0, -8.0, q.x) * 0.55;        // ovada ince bir ışık şeridi
	a *= mix(1.0, 0.62 * (1.0 - max(ord * 0.90, yol_)), smoothstep(-13.0, -22.0, q.y));
	// sur: solu gölgede, orada yalnız iki burç ışıkta; sağı güneşte
	float sg = max(smoothstep(2.0, -14.0, q.x + w * 1.5 + ka * 0.3), smoothstep(48.0, 64.0, q.x + w * 1.5));
	sg *= smoothstep(8.0, 16.0, abs(q.x + 50.0 + w));
	return mix(a, sg, smoothstep(-90.0, -98.0, q.y));
}
float bulut_pay(vec2 q) { return 1.0 - leke_pay(q) * leke_g; }
"""


## Bulut gölgesini alan malzeme (ışığı `is_gun` satırından geçen her gövde): `merkez` Kok'tan yazılır
static func bulut_kod(k: String) -> String:
	k = k.replace("varying float sis_l;", "varying float sis_l;" + KOD_BULUT)
	k = k.replace("	EMISSION = cik(is_l);", "	bulut_l = is_t0.y < 1.001 ? bulut_pay((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz - merkez) : 1.0;\n	EMISSION = cik(is_l);")
	return k.replace("vec3 g = e * nl * al_l;", "if (LIGHT_IS_DIRECTIONAL) e *= bulut_l;\n	vec3 g = e * nl * al_l;")


static func mevzi_kod(k: String) -> String:
	k = bulut_kod(k)
	k = k.replace("varying float sis_l;", "varying float sis_l;\nuniform float taban = 0.0;\nuniform vec3 gok_yon = vec3(-0.34, 0.10, 0.46);")
	return k.replace("e *= is_t0.y < 1.001 ? golge_ton : vec3(1.0);", """if (is_t0.y < 1.001) {
		e *= golge_ton * clamp(1.0 + dot(nw, gok_yon), 0.50, 1.55);
		float yk0 = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y - taban;
		e += is_alt.rgb * vec3(1.30, 1.02, 0.74) * exp(-max(yk0, 0.0) / 0.85) * (0.62 - 0.50 * nw.y) * smoothstep(-0.2, 0.15, yk0);
	} else e *= vec3(0.66, 0.86, 1.18);""")


static func malzeme(kume: String) -> Material:
	if not _mal.has(kume):
		if TAS.var_mi(kume):            # dökümhanenin kümeleri (eşya, dev top): aynı doku, mevzinin kendi malzemesi
			_mal[kume] = ISIK.malzeme(load(TAS.YOL + kume + "_renk.jpg"), load(TAS.YOL + kume + "_orm.jpg"), load(TAS.YOL + kume + "_normal.jpg"))
		else:
			_mal[kume] = ISIK.malzeme(load(YOL + kume + "_renk.webp"), load(YOL + kume + "_orm.webp"), load(YOL + kume + "_normal.jpg"))
		if kume == "dev_namlu" and not OS.has_environment("GDERI_ISIK0"):
			ISIK.ortakla(_mal[kume], _tunc_kod())
		elif kume == "bat_depo" and not OS.has_environment("GDERI_ISIK0"):
			ISIK.ortakla(_mal[kume], mevzi_kod(_bez_kod()))
		else:
			ISIK.ortakla(_mal[kume], mevzi_kod(ISIK.KOD_ORTAK))
	return _mal[kume]


## Depo atlası, 3,7 m'nin üstündeki sancaklar gece kendiliğinden yanar gibi durmasın: bezin payı `bez_gece` ile kısılır
static func _bez_kod() -> String:
	return ISIK.KOD_ORTAK.replace("void fragment() {", """uniform float bez_gece = 1.0;
varying float sy;
void vertex() { sy = smoothstep(3.6, 4.0, VERTEX.y); }
void fragment() {""").replace("vec3 a = dog(a0);", "a0 *= mix(1.0, bez_gece, sy);\n	vec3 a = dog(a0);")


## Dev namlunun tuncu: aynı atlas, ama tek düz turuncu değil. Elin değdiği kuşak ve çıkıntılar cilalı ve açık, çukurlar koyu yeşil-kahve,
## karnı kirli, dudağı isli; metal ufuk çizgisini gösterir (gök koyulaşır, ufuk parlar).
static func _tunc_kod() -> String:
	var k := ISIK.KOD_ORTAK
	k = k.replace("void fragment() {", """varying vec3 np;
uniform vec3 golge_yon = vec3(0.74, 0.25, -0.62);      // güneşin tersi: gölgedeki yüz mat turuncu kalmasın, açık göğü ve ufku yansıtsın
void vertex() { np = VERTEX; }
float kh(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
float gur(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(kh(i), kh(i + vec3(1, 0, 0)), f.x), mix(kh(i + vec3(0, 1, 0)), kh(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(kh(i + vec3(0, 0, 1)), kh(i + vec3(1, 0, 1)), f.x), mix(kh(i + vec3(0, 1, 1)), kh(i + vec3(1)), f.x), f.y), f.z);
}
void fragment() {""")
	k = k.replace("	vec3 a = dog(a0);", """	float cukur = 1.0 - smoothstep(0.28, 0.86, o.r);
	float g1 = gur(np * vec3(1.7, 1.7, 1.1) + 3.0), g2 = gur(np * 5.3 + 11.0), g3 = gur(np * 17.0);
	float el = smoothstep(-0.75, -0.15, np.y) * (1.0 - smoothstep(0.30, 0.85, np.y)) * smoothstep(0.36, 0.60, g1 * 0.7 + g2 * 0.3);      // elin ve ipin değdiği yükseklik
	float cila = clamp(el * 0.9 + 0.35 * smoothstep(0.52, 0.72, g2), 0.0, 1.0) * (1.0 - cukur);
	float kir = clamp(smoothstep(0.15, -0.85, np.y) * (0.35 + 0.9 * g1) + 0.25 * smoothstep(0.55, 0.80, g3 * 0.5 + g1 * 0.5), 0.0, 1.0);
	float isl = smoothstep(-4.05, -4.62, np.z) * smoothstep(0.25, 0.75, g2 * 0.6 + g1 * 0.6);
	a0 = mix(dot(a0, vec3(0.30, 0.59, 0.11)) * vec3(1.08, 1.0, 0.84), a0, 0.72);
	a0 *= mix(0.82, 1.16, smoothstep(0.30, 0.70, g1)) * mix(vec3(1.0), vec3(1.13, 1.10, 1.00), cila);
	a0 = mix(a0, mix(vec3(0.150, 0.125, 0.075), vec3(0.115, 0.165, 0.130), smoothstep(0.40, 0.65, g2)), cukur * 0.80);
	a0 *= mix(vec3(1.0), vec3(0.60, 0.57, 0.54), kir * 0.75);
	isl *= smoothstep(1.02, 0.86, length(np.xy));          // is ağzın içinde ve alnında; dudağın dış çemberi elle silinmiş, parlak
	a0 = mix(a0, vec3(0.085, 0.078, 0.072), isl * 0.62);
	o.g = clamp(o.g * mix(1.18, 0.62, cila) + 0.22 * cukur + 0.16 * kir + 0.30 * isl, 0.16, 1.0);
	o.b *= 1.0 - 0.55 * max(cukur, max(kir * 0.6, isl));
	vec3 a = dog(a0);""")
	k = k.replace("g += e * is_ggx(NORMAL, VIEW, LIGHT, ROUGHNESS) * fr * SPECULAR_AMOUNT;",      # düz kilit dişi güneşi ayna gibi yansıtıp beyaza yanıyordu: parıltı yumuşak tavana yaslanır
		"vec3 pr = e * is_ggx(NORMAL, VIEW, LIGHT, ROUGHNESS) * fr * SPECULAR_AMOUNT; g += pr / (1.0 + 0.75 * max(pr.r, max(pr.g, pr.b)));")
	return k.replace("is_yansi(r.y, kaba) * F * o.r * (1.0 - 0.45 * kaba) * yans", "is_yansi(r.y, kaba) * (mix(0.50, 1.55, smoothstep(-0.16 - kaba * 0.2, 0.14 + kaba * 0.2, r.y)) * mix(1.0, 0.52, smoothstep(0.22, 0.95, r.y)) + (0.85 + 0.75 * smoothstep(0.0, 0.7, dot(nw, golge_yon))) * exp(-pow((r.y - 0.07) / (0.07 + 0.30 * kaba), 2.0)) * step(is_t0.y, 1.001)) * F * mix(vec3(1.0), a / max(max(a.r, a.g), 0.02), mix(0.42, 0.88, smoothstep(0.02, 0.30, pow(1.0 - min(nv, 1.0), 5.0)))) * (1.0 - 0.70 * cukur) * o.r * (1.0 - 0.45 * kaba) * yans + step(is_t0.y, 1.001) * smoothstep(-0.05, 0.6, dot(nw, golge_yon)) * is_ust.rgb * mix(vec3(1.0), a / max(max(a.r, a.g), 0.02), 0.72) * (0.04 + 0.95 * pow(1.0 - min(nv, 1.0), 2.8)) * smoothstep(-0.30, 0.45, r.y) * o.r * (1.0 - 0.6 * cukur) + (is_t0.y < 1.001 ? 1.0 : 0.25) * is_alt.rgb * vec3(1.02, 1.0, 0.92) * mix(a, vec3(dot(a, vec3(0.3, 0.6, 0.1))), 0.25) * (0.55 + 0.45 * o.r) * smoothstep(0.25, -0.75, nw.y) * 0.85")


static func ag(kume: String, parca: String) -> Mesh:
	if kume == "mevzi_esya":
		return TAS.ag(kume, parca)
	if not _ag.has(kume):
		var d := {}
		if not ResourceLoader.exists(YOL + kume + ".glb"):
			_ag[kume] = d
			return null
		var s: Node = (load(YOL + kume + ".glb") as PackedScene).instantiate()
		for n in ([s] + s.find_children("*", "MeshInstance3D", true, false)):
			if n is MeshInstance3D:
				d[String(n.name)] = (n as MeshInstance3D).mesh
		s.free()
		_ag[kume] = d
	return (_ag[kume] as Dictionary).get(parca)


static func _ekle(kok: Node3D, m: Mesh, mal: Material, ad: String, golge := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = m
	mi.material_override = mal
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kok.add_child(mi)
	return mi


## [[parça, dönüşüm], …] → tek ağ
static func _birlestir(kume: String, liste: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in liste:
		var m := ag(kume, q[0])
		if m == null:
			push_warning("batarya_kit: parça yok %s/%s" % [kume, q[0]])
			continue
		st.append_from(m, 0, q[1])
		if String(q[0]).begins_with("Sancak"):
			st.append_from(_ters(m), 0, q[1])        # bezin arka yüzü (malzeme arka yüzü çizmez)
	return st.commit()


## Aynı ağın içi dışına çevrilmişi
static func _ters(m: Mesh) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i in n.size():
		n[i] = -n[i]
	for t in range(0, ix.size(), 3):
		var g := ix[t]
		ix[t] = ix[t + 1]
		ix[t + 1] = g
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_INDEX] = ix
	var o := ArrayMesh.new()
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return o


static func _xf(q: Array) -> Transform3D:
	var b := Basis.from_euler(Vector3(q[6], q[5], q[7]) * PI / 180.0) * Basis.from_scale(Vector3.ONE * float(q[8]))
	return Transform3D(b, Vector3(q[2], q[3], q[4]))


## Mevziyi kurar. `g` topun kökü, `ekran` Screen düğümü. `kapi`: arkası açık (28o), yan duvar z 3,3'te biter. `yan`: yan sepet sıraları var mı.
static func kur(g: Node3D, ekran: Node3D, isiklar: Array, kapi := false, yan := true) -> Node3D:
	var kok := Kok.new()
	kok.name = "Batarya"
	kok.top_level = true
	kok.ekran = ekran
	g.add_child(kok)
	var yakin := Node3D.new()
	yakin.name = "Yakin"
	kok.add_child(yakin)
	# --- atlas atlas birleşik eşya
	var kumeler := {}
	for q: Array in YER.ESYA:
		if q[4] > 11.2 or (absf(q[2]) > 12.6 and ((kapi and q[4] > 3.4) or not yan)):
			continue            # geri çit build_great_gun'da; kapılı mevzide yan duvarın arkası açık
		(kumeler.get_or_add(q[0], []) as Array).append([q[1], _xf(q)])
	if ag("bat_toprak", "Toprak") != null:      # diplerdeki toprak yığını, taşlar; kuru ot
		_ekle(yakin, _yatir_teget(ag("bat_toprak", "Toprak")), _yer_turev("yigin", yer_malzeme(false), 2.0), "Yigin", false)
		_ekle(yakin, ag("bat_toprak", "Ot"), ot_malzeme(), "Ot", false)
	for k: String in kumeler:
		if k != "mevzi_esya" and not ResourceLoader.exists(YOL + k + ".glb"):
			continue
		_ekle(yakin, _birlestir(k, kumeler[k]), malzeme(k), "Esya_" + k)
	_ekle(yakin, ag("bat_iskele", "Iskele"), malzeme("bat_iskele"), "Iskele")
	var dos: Array = [["DosemeKenar", Transform3D.IDENTITY], ["DosemeOrta", Transform3D.IDENTITY]]
	_ekle(yakin, _birlestir("bat_doseme", dos), malzeme("bat_doseme"), "Doseme", false)
	kok.siper = _ekle(yakin, ag("bat_siperlik", "Siperlik"), malzeme("bat_siperlik"), "Siperlik")
	if ag("bat_alet", "Kirba") != null:           # siperliğin iç yüzünde asılı iş eşyası (onunla birlikte kalkar)
		for q: Array in [["HalatKangal", Vector3(-1.02, -2.30, 0.075), 4.0], ["Kirba", Vector3(-0.44, -2.46, 0.075), -5.0]]:
			var asili := _ekle(kok.siper, ag("bat_alet", q[0]), malzeme("bat_alet"), "Asili" + String(q[0]))
			asili.position = q[1]
			asili.rotation_degrees.z = q[2]
			asili.visibility_range_end = 40.0
	kok.halat = _coklu(yakin, "HalatBoy")
	kok.dugum = _coklu(yakin, "HalatDugum")
	kok.tambur = _coklu(yakin, "Bocurgat")
	_zemin(yakin)
	_basma(kok)
	for n in yakin.get_children():
		(n as GeometryInstance3D).lod_bias = 6.0
		(n as GeometryInstance3D).visibility_range_end = UZAK
		(n as GeometryInstance3D).visibility_range_end_margin = 4.0
	# --- uzak düzey
	if ag("bat_uzak", "UzakMevzi") != null:
		var uz := Node3D.new()
		uz.name = "Uzak"
		kok.add_child(uz)
		_ekle(uz, ag("bat_uzak", "UzakMevzi"), malzeme("bat_uzak"), "UzakMevzi")
		kok.siper_uzak = _ekle(uz, ag("bat_uzak", "UzakSiperlik"), malzeme("bat_uzak"), "UzakSiperlik")
		_ekle(uz, ag("bat_yer", "Yer"), yer_malzeme(true), "UzakYer", false)
		for n in uz.get_children():
			(n as GeometryInstance3D).visibility_range_begin = UZAK
			(n as GeometryInstance3D).visibility_range_begin_margin = 4.0
	for y: Vector3 in YER.MESALE:
		if y.z < 11.0:
			kok.mesale(y, isiklar)
	kok.isiklar = isiklar
	kok.kalabalik = kalabalik_giydir
	kok.sur_mal = sur_golge_mal
	kok.yara_mal = sur_yara_mal
	kok.yara_ag = ag("bat_yara", "Yara")
	kok.ova_mal = ova_leke_mal
	kok.hepsi_mal = func() -> Array: return _mal.values()
	kok.leke = LEKE
	kok.moloz_mal = moloz_malzeme
	kok.ates_mal = sur_ates_mal
	kok.sirik = func() -> Mesh: return ag("bat_depo", "Direk")
	kok.agac_mal = malzeme("bat_depo")
	if malzeme("bat_depo") is ShaderMaterial:
		kok.yerler = [yer_malzeme(false), yer_malzeme(true), yer_malzeme(true, true), _yer_turev("yigin", yer_malzeme(false), 2.0), ova_malzeme()]
		var ml := PackedVector3Array()
		for y: Vector3 in YER.MESALE:
			ml.append(Vector3(y.x, y.z, 0.45 if y.z > 11.0 else 1.0))
		ml.resize(8)
		for i in 4:                          # ovanınki dünya ölçüsünde: halka yalnız mevzinin yerinde
			kok.yerler[i].set_shader_parameter("mesale", ml)
		kok.bezler = [malzeme("bat_depo") as ShaderMaterial, _sancak_mal()]
	for k: String in ["bat_iskele", "bat_siperlik", "bat_sepet", "bat_depo", "bat_doseme", "bat_alet", "mevzi_esya"]:
		if malzeme(k) is ShaderMaterial:
			kok.esyalar.append(malzeme(k) as ShaderMaterial)
	if TAS.var_mi("dev_namlu"):
		kok.tunc = malzeme("dev_namlu") as ShaderMaterial
	if ot_malzeme() is ShaderMaterial:
		kok.esyalar.append(ot_malzeme())
	kok.guncelle(true)
	return kok


## Geri çit, sancaklar, seyirci hattının meşaleleri (oyuncunun mevzide olduğu bölümler: build_great_gun)
static func cit(g: Node3D) -> bool:
	var kok := g.get_node_or_null("Batarya") as Kok
	if kok == null:
		return false
	var l: Array = []
	for q: Array in YER.ESYA:
		if q[4] > 11.2:
			l.append([q[1], _xf(q)])
	var mi := _ekle(kok.get_node("Yakin"), _birlestir("bat_depo", l), malzeme("bat_depo"), "Cit")
	mi.visibility_range_end = UZAK
	for y: Vector3 in YER.MESALE:
		if y.z > 11.0:
			kok.mesale(y, kok.isiklar)
	return true


## Arkası açık mevzide (28o) iki yanın kazıklı halat çiti: x ±12,3, z 3,4 … 11,6
static func yan_cit(g: Node3D) -> bool:
	var kok := g.get_node_or_null("Batarya") as Kok
	if kok == null:
		return false
	var l: Array = []
	for sx: float in [-12.3, 12.3]:
		for i in 5:
			l.append([["CitKazikA", "CitKazikC", "CitKazikB"][i % 3], Transform3D(Basis(Vector3.UP, i * 1.3 + sx), Vector3(sx, 0, 3.4 + i * 2.05))])
		for i in 4:
			l.append(["CitIpA" if i % 2 == 0 else "CitIpB", Transform3D(Basis(Vector3.UP, -PI * 0.5) * Basis.from_scale(Vector3(2.05 / 2.75, 1, 1)), Vector3(sx, 0, 3.4 + i * 2.05))])
	_ekle(kok.get_node("Yakin"), _birlestir("bat_depo", l), malzeme("bat_depo"), "YanCit").visibility_range_end = UZAK
	return true


## Ordugâhın ateşleri kısılırken (32o, "Sükût!") mevzinin meşaleleri de kısılır
static func mesale_kis(g: Node3D, oran: float, sure: float) -> void:
	var kok := g.get_node_or_null("Batarya") as Kok
	if kok != null:
		kok.create_tween().tween_method(kok.kis, kok.kisik, oran, sure)


static func _coklu(kok: Node3D, parca: String) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ag("bat_iskele", parca)
	mm.instance_count = 2 * HALAT_N if parca == "HalatBoy" else 2
	var mi := MultiMeshInstance3D.new()
	mi.name = parca
	mi.multimesh = mm
	mi.material_override = malzeme("bat_iskele")
	mi.custom_aabb = AABB(Vector3(-6, -1, -12), Vector3(12, 8, 8))
	kok.add_child(mi)
	return mi


# ---------------------------------------------------------------- zemin

## İç bölge opak, dış halka saydam kenarla ovaya karışır (iki çizim)
static func _zemin(kok: Node3D) -> void:
	var a := ag("bat_yer", "Yer").surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var ic := PackedInt32Array()
	var dis := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		var en := 99.0
		for k in 3:
			var p := v[ix[t + k]]
			en = minf(en, minf(minf(p.x - YER_ALAN.x, YER_ALAN.x + YER_ALAN.z - p.x), minf(p.z - YER_ALAN.y, YER_ALAN.y + YER_ALAN.w - p.z)))
		var h: PackedInt32Array = ic if en > 3.4 else dis
		h.append(ix[t])
		h.append(ix[t + 1])
		h.append(ix[t + 2])
		if en > 3.4:
			ic = h
		else:
			dis = h
	for q: Array in [[ic, false], [dis, true]]:
		if (q[0] as PackedInt32Array).is_empty():
			continue
		a[Mesh.ARRAY_INDEX] = q[0]
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_ekle(kok, m, yer_malzeme(q[1]), "YerKenar" if q[1] else "Yer", false)


## Kişiler ÇİZİLEN yüze basar: yerin ve döşeme tahtalarının üst yüzü ayak ışını (Unclip.floor_hit) için üçgen çarpışma olur. Görünmez
## düz levha (y 0) ışında sayılmıyor, ayak onun altındaki ovaya (−3,4 cm) iniyordu. Oyuncu muaf: yolu ve göz yüksekliği eskisi gibi.
static func _basma(kok: Kok) -> void:
	var yuz := PackedVector3Array()
	for q: Array in [["bat_yer", "Yer"], ["bat_doseme", "DosemeKenar"], ["bat_doseme", "DosemeOrta"]]:
		var f := ag(q[0], q[1]).get_faces()
		for i in range(0, f.size(), 3):
			var n := (f[i + 2] - f[i]).cross(f[i + 1] - f[i])
			if n.y > 0.35 * n.length() and maxf(f[i].y, maxf(f[i + 1].y, f[i + 2].y)) < 0.35:
				yuz.append_array(PackedVector3Array([f[i], f[i + 1], f[i + 2]]))
	var b := StaticBody3D.new()
	b.name = "Basma"
	var s := CollisionShape3D.new()
	var c := ConcavePolygonShape3D.new()
	c.set_faces(yuz)
	s.shape = c
	b.add_child(s)
	b.set_meta("no_climb", true)
	kok.add_child(b)
	kok.basma = b


## Zeminin dokularını ve gölgelendiricisini paylaşan ayrı malzeme (kendi saat ayarıyla: gölge tonu, güneş payı ona da yazılır)
static func _yer_turev(ad: String, kaynak: ShaderMaterial, kip: float) -> ShaderMaterial:
	if not _mal.has(ad):
		var m: ShaderMaterial = ISIK.malzeme(null, null, null)
		m.shader = kaynak.shader
		for a: String in YER_DOKU:
			m.set_shader_parameter(a, kaynak.get_shader_parameter(a))
		m.set_shader_parameter("kip", kip)
		_mal[ad] = m
	return _mal[ad]


## Dokusuz, köşe renkli malzeme (kuru ot, namlu içi): ışığı mevzininkiyle aynı. `renk`: doğrudan gölgelendirici ifadesi (sRGB)
static func _koseli(ad: String, renk: String, kaba: float, cift: bool) -> ShaderMaterial:
	if not _mal.has(ad):
		var m: ShaderMaterial = ISIK.malzeme(null, null, null)
		var s := Shader.new()
		var k: String = ISIK.KOD if OS.has_environment("GDERI_ISIK0") else ISIK.KOD_ORTAK
		if cift:
			k = k.replace("cull_back", "cull_disabled")
		k = k.replace("vec3 o = texture(orm, UV).rgb;", "vec3 o = vec3(1.0, %.3f, 0.0);" % kaba)
		k = k.replace("texture(renk, UV).rgb * ton * mix(vec3(1.0), COLOR.rgb, kose)", renk)
		if ad == "ot":
			k = bulut_kod(k)
		k = k.replace("vec3 nm = texture(kabart, UV).rgb;", "vec3 nm = vec3(0.5, 0.5, 1.0);")
		s.code = k
		m.shader = s
		_mal[ad] = m
	return _mal[ad]


## Kuru ot tutamları: köşe rengi R kökten uca, G solukluk; iki yüzü de görünür
static func ot_malzeme() -> ShaderMaterial:
	return _koseli("ot", "mix(vec3(0.16, 0.18, 0.07), mix(vec3(0.34, 0.43, 0.14), vec3(0.58, 0.53, 0.27), COLOR.g), COLOR.r)", 0.9, true)


## Düz teğet (dünyanın x ekseni): yer dokusunun kabartması x/z'de tanımlı
static func _yatir_teget(m: ArrayMesh) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var yt: PackedFloat32Array = ag("bat_yer", "Yer").surface_get_arrays(0)[Mesh.ARRAY_TANGENT]
	var t := PackedFloat32Array()
	t.resize(n.size() * 4)
	for i in n.size():
		var x := (Vector3.RIGHT - n[i] * n[i].x).normalized()
		t[i * 4] = x.x
		t[i * 4 + 1] = x.y
		t[i * 4 + 2] = x.z
		t[i * 4 + 3] = yt[3]
	a[Mesh.ARRAY_TANGENT] = t
	var o := ArrayMesh.new()
	o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return o


## Yer malzemesi: dis_isik ışığı + dört katman (çiğnenmiş, çamur, kuru ot, toprak) + pişmiş maske ve iz kabartması
static func yer_malzeme(kenar: bool, duz := false) -> ShaderMaterial:
	var ad := "yer%d%d" % [int(kenar), int(duz)]
	if not _mal.has(ad):
		var m: ShaderMaterial = ISIK.malzeme(null, null, null)
		if not _yer_kod.has(kenar):
			var ortak := not OS.has_environment("GDERI_ISIK0")
			var k := ISIK.KOD_ORTAK if ortak else ISIK.KOD
			k = k.replace("uniform vec3 ton = vec3(1.0);", KOD_YER_UST + "uniform vec3 ton = vec3(1.0);")
			k = k.replace("void fragment() {", KOD_YER + "void fragment() {\n\tvec3 yo; vec3 yr; vec3 yn; float yk; yer(COLOR, yo, yr, yn, yk);")
			k = k.replace("vec3 o = texture(orm, UV).rgb;", "vec3 o = yo;")
			k = k.replace("vec3 a0 = texture(renk, UV).rgb * ton * mix(vec3(1.0), COLOR.rgb, kose);", "vec3 a0 = yr * ton;")
			k = k.replace("vec3 nm = texture(kabart, UV).rgb;", "vec3 nm = yn;")
			k = k.replace("ao_l = mix(1.0, o.r, parca_ao);", "ao_l = min(1.0, mix(1.0, o.r, parca_ao));")
			# düz yer: ortam yönlü (gölgedeki pütür ve iz okunsun), rengi mavi-gri, mor değil
			k = k.replace("e *= is_t0.y < 1.001 ? golge_ton : vec3(1.0);", """if (is_t0.y < 1.001) e *= golge_ton * vec3(1.16, 1.0, 0.78) * clamp(1.0 + 1.5 * dot(nw.xz, gok_yon.xz * 1.8), 0.45, 1.8);
	else e *= vec3(0.52, 0.76, 1.12);          // gece: meşale halkasının dışı ayın soğuk mavisi
	bulut = 1.0;
	vec2 bd = max(max(vec2(-19.0, -16.0) - yp.xz, yp.xz - vec2(19.0, 21.0)), vec2(0.0));
	bulut = mix(1.0, smoothstep(0.30, 0.62, leke(yp.xz / 61.0 + 0.13, 2.0) * 0.75 + leke(yp.xz / 23.0 + 0.4, 0.0) * 0.25), smoothstep(0.0, 16.0, length(bd)) * 0.25);
	bulut *= is_t0.y < 1.001 ? bulut_pay(yp.xz) : 1.0;""")
			k = k.replace("varying float sis_l;", """varying float sis_l;
uniform vec3 gok_yon = vec3(-0.34, 0.10, 0.46);
varying float bulut;""" + KOD_BULUT + """
uniform float havuz = 0.0;
uniform vec3 mesale[8];
vec3 halka_isik(vec2 q) {
	vec3 t = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		if (mesale[i].z > 0.0) {
			float u = length(q - mesale[i].xy);
			t += mesale[i].z * (vec3(1.0, 0.60, 0.26) * 0.95 * exp(-u * u / 3.4) + vec3(1.0, 0.46, 0.17) * 0.34 * exp(-u * u / 17.0));
		}
	}
	return t * havuz;
}""")
			k = k.replace("is_l = al_l * e * o.r +", "is_l = al_l * halka_isik(yp.xz) * mix(0.75, 1.25, o.r) + al_l * e * o.r +")
			k = k.replace("vec3 g = e * nl * al_l;", "if (LIGHT_IS_DIRECTIONAL) e *= bulut;\n	vec3 g = e * nl * al_l;")
			if kenar:
				k = k.replace("ALBEDO = a0;", "ALBEDO = a0;\n\tALPHA = yk;")
			var s := Shader.new()
			s.code = k
			_yer_kod[kenar] = s
		m.shader = _yer_kod[kenar]
		m.set_shader_parameter("katman", load(YOL + "bat_yer_kat.webp"))
		m.set_shader_parameter("katman_n", load(YOL + "bat_yer_katn.jpg"))
		m.set_shader_parameter("maske", _tek_renk(Color(1.0, 0.0, 0.18, 0.0)) if duz else load(YOL + "bat_yer_maske.png"))
		m.set_shader_parameter("iz", _tek_renk(Color(0.502, 0.502, 0.5)) if duz else load(YOL + "bat_yer_iz.jpg"))
		m.set_shader_parameter("iz_d", _tek_renk(Color(0.502, 0.502, 0.5)) if duz else load(YOL + "bat_yer_izd.jpg"))
		m.set_shader_parameter("alan_iz", YER_ORTA)
		m.set_shader_parameter("boya", _tek_renk(Color(0.30, 0.35, 0.50)) if duz else load(YOL + "bat_yer_boya.jpg"))
		m.set_shader_parameter("alan", YER_ALAN)
		m.set_shader_parameter("yesil", 0.0 if duz else 1.0)
		if not duz:
			m.set_shader_parameter("ot_m", load(YOL + "bat_yer_ot.png"))
		_mal[ad] = m
	return _mal[ad]


## Mevzinin çevresindeki ova: aynı dört katmanlı zemin, kenarı 34 m boyunca yama yama söner; düz, dokusuz ovanın üstüne tek saydam çizim.
## `m` topun kökü (y 0), `yuk` ova yüksekliği (x, z → y). Mevzinin opak zemininin altı boş bırakılır.
const OVA := Rect2(-78, -66, 156, 112)

static func ova_ortu(ebeveyn: Node3D, m: Vector3, yuk: Callable, siper := false) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ad := 4.0
	var nx := int(OVA.size.x / ad)
	var nz := int(OVA.size.y / ad)
	for j in nz + 1:
		for i in nx + 1:
			var x := OVA.position.x + i * ad
			var z := OVA.position.y + j * ad
			st.set_normal(Vector3.UP)
			st.set_tangent(Plane(1, 0, 0, 1))
			st.set_uv(Vector2(x, z) * 0.1)
			st.add_vertex(Vector3(x, float(yuk.call(m.x + x, m.z + z)) - m.y + 0.035, z))
	for j in nz:
		for i in nx:
			var k := Rect2(OVA.position + Vector2(i, j) * ad, Vector2.ONE * ad)
			if Rect2(-13.4, -11.4, 26.8, 26.8).encloses(k):
				continue
			var a := j * (nx + 1) + i
			for q: int in [a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1]:
				st.add_index(q)
	var mi := _ekle(ebeveyn, st.commit(), ova_malzeme(), "OvaOrtu", false)
	mi.position = m
	mi.visibility_range_end = 260.0
	(mi.material_override as ShaderMaterial).set_shader_parameter("siper_n", PackedVector2Array(SIPER) if siper else PackedVector2Array([Vector2(0, 900), Vector2(1, 900), Vector2(2, 900), Vector2(3, 900), Vector2(4, 900), Vector2(5, 900), Vector2(6, 900), Vector2(7, 900)]))
	_ova_dokuntu(ebeveyn, m, yuk, siper)
	_ova_ot(ebeveyn, m, yuk, siper)
	if siper:
		ova_siper(ebeveyn, m, yuk)


## Ovanın ot öbekleri: gölgelendiricideki yeşil lekelerin yerine (aynı maske) dikilen saplar, tek çoklu çizim
static func _ova_ot(ebeveyn: Node3D, m: Vector3, yuk: Callable, siper: bool) -> void:
	var im := (load(YOL + "bat_ova_maske.png") as Texture2D).get_image()
	if im.is_compressed():
		im.decompress()
	var r := RandomNumberGenerator.new()
	r.seed = 1722
	var yol := _siper_yol()
	var xs: Array[Transform3D] = []
	for i in 2700:
		var p := Vector2(r.randf_range(-58, 58), r.randf_range(-46, 34))
		if Rect2(-15.5, -14, 31, 31).has_point(p) or r.randf() > 1.15 - p.length() / 62.0:
			continue
		var g := im.get_pixel(clampi(int((p.x - OVA.position.x) / OVA.size.x * im.get_width()), 0, im.get_width() - 1), clampi(int((p.y - OVA.position.y) / OVA.size.y * im.get_height()), 0, im.get_height() - 1))
		if g.b < 0.40 or g.g > 0.2 or g.a > 0.25:
			continue
		if siper:
			var yk := yol.get_closest_point(Vector3(p.x, 0, p.y))
			if Vector2(yk.x, yk.z).distance_to(p) < 5.0:
				continue
		xs.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis.from_scale(Vector3(1.25, r.randf_range(0.45, 0.90), 1.25)), Vector3(p.x, float(yuk.call(m.x + p.x, m.z + p.y)) - m.y - 0.01, p.y)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Nature.tuft()
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
		mm.set_instance_color(i, Color("5c6430").lerp(Color("8a7f48"), r.randf() * 0.8).darkened(r.randf() * 0.25))
	var mi := MultiMeshInstance3D.new()
	mi.name = "OvaOt"
	mi.multimesh = mm
	mi.material_override = Nature.grass_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 120.0
	ebeveyn.add_child(mi)
	mi.position = m


## Mevzinin önündeki yaklaşma siperi (yalnız kuşatma günlerinde, son hücumda yok): 35-60 m ötede kıvrılan hendek, sura bakan yanında
## 1 m'lik yığın, içinde omzundan yukarısı görünen dokuz kişi, |x| > 34'te iki kişi ayakta. Çarpışması yok, dört çizim.
const SIPER: Array[Vector2] = [Vector2(-42, -55), Vector2(-31, -47), Vector2(-20, -49.5), Vector2(-9, -42), Vector2(1, -44.5), Vector2(10, -38.5), Vector2(19, -41), Vector2(30, -34)]

static func _siper_yol() -> Curve3D:
	var c := Curve3D.new()
	for i in SIPER.size():
		var a: Vector2 = SIPER[maxi(i - 1, 0)]
		var b: Vector2 = SIPER[mini(i + 1, SIPER.size() - 1)]
		var t := (b - a).normalized() * 1.9
		c.add_point(Vector3(SIPER[i].x, 0, SIPER[i].y), Vector3(-t.x, 0, -t.y), Vector3(t.x, 0, t.y))
	return c


## Kalabalık kalıbının uzak hâli: köşeler `h` metrelik gözlere toplanır (45 m ötede bir göz bir pikselden küçük), sönen üçgenler atılır
static func _seyrelt(m: Mesh, h: float) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var c = a[Mesh.ARRAY_COLOR]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var goz := {}
	var es := PackedInt32Array()
	es.resize(v.size())
	var ort: Array[Vector3] = []
	var yon: Array[Vector3] = []
	var ilk := PackedInt32Array()
	var say := PackedInt32Array()
	for i in v.size():
		var k := Vector3i((v[i] / h).round())
		if not goz.has(k):
			goz[k] = ort.size()
			ort.append(Vector3.ZERO)
			yon.append(Vector3.ZERO)
			ilk.append(i)
			say.append(0)
		var g: int = goz[k]
		es[i] = g
		ort[g] += v[i]
		yon[g] += n[i]
		say[g] += 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for g in ort.size():
		st.set_normal(yon[g].normalized() if yon[g].length() > 0.01 else n[ilk[g]])
		st.set_uv(u[ilk[g]])
		st.set_color((c as PackedColorArray)[ilk[g]] if c is PackedColorArray and not (c as PackedColorArray).is_empty() else Color.WHITE)
		st.set_tangent(Plane(1, 0, 0, 1))
		st.add_vertex(ort[g] / float(say[g]))
	var var_ := {}
	for i in range(0, ix.size(), 3):
		var p := es[ix[i]]
		var q := es[ix[i + 1]]
		var r := es[ix[i + 2]]
		if p == q or q == r or p == r:
			continue
		var an := Vector3i(mini(p, mini(q, r)), maxi(p, maxi(q, r)), p + q + r)
		if var_.has(an):
			continue
		var_[an] = true
		st.add_index(p)
		st.add_index(q)
		st.add_index(r)
	return st.commit()


## Ovaya serpilen parçanın seyrek ağı: 20 m'den yakından görülmez
static func _uzak_ag(kume: String, parca: String) -> Mesh:
	var ad := "uzak_" + parca
	if not _ag.has(ad):
		var a := ag(kume, parca)
		if a == null:
			return null
		var b := a.get_aabb().size
		var orta := b.x + b.y + b.z - maxf(b.x, maxf(b.y, b.z)) - minf(b.x, minf(b.y, b.z))
		_ag[ad] = a if parca in ["SepetUzak", "Ok"] else _seyrelt(a, orta * (0.27 if kume == "bat_depo" else 0.55))
	return _ag[ad]


static func ova_siper(ebeveyn: Node3D, m: Vector3, yuk: Callable) -> void:
	if not var_mi():
		return
	var c := _siper_yol()
	var boy := c.get_baked_length()
	var g := FastNoiseLite.new()
	g.seed = 4153
	g.frequency = 0.16
	# kesit: topun yanından (+) sura doğru (-); [uzaklık, yükseklik, köşe rengi]
	var kes := [[3.1, -0.10, 0.66], [2.3, 0.20, 0.76], [1.55, 0.36, 0.86], [1.12, 0.28, 0.50], [0.90, 0.10, 0.20], [-0.62, 0.09, 0.15], [-0.80, 0.55, 0.24], [-1.05, 1.00, 0.52], [-1.75, 0.94, 0.88], [-2.7, 0.36, 0.76], [-3.7, -0.10, 0.66]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var N := int(boy / 1.05)
	for i in N + 1:
		var s := boy * i / N
		var p := c.sample_baked(s)
		var d := (c.sample_baked(minf(s + 0.3, boy)) - c.sample_baked(maxf(s - 0.3, 0.0))).normalized()
		var y := Vector3(-d.z, 0, d.x)               # topa bakan yan
		var uc := smoothstep(0.0, 4.5, minf(s, boy - s))
		for k in kes.size():
			var o: float = kes[k][0] * (1.0 + g.get_noise_2d(s * 1.3, k * 7.0) * (0.10 if k in [4, 5] else 0.34)) * (0.55 + 0.45 * uc)
			var v := p + y * o
			var h: float = kes[k][1]
			if h > 0.12:
				h = h * uc * (1.0 + g.get_noise_2d(s * 0.7, 60.0 + (30.0 if k > 5 else 0.0)) * 0.55) + g.get_noise_2d(v.x * 3.0, v.z * 3.0) * 0.16 * uc
			v.y = float(yuk.call(m.x + v.x, m.z + v.z)) - m.y + minf(h, 1.12)
			var t: float = lerpf(0.66, kes[k][2], uc) * (1.0 + g.get_noise_2d(v.x * 2.2, v.z * 2.2) * 0.22)
			st.set_color(Color(t, t * 0.965, t * 0.90))
			st.set_uv(Vector2(v.x, v.z) * 0.1)
			st.set_tangent(Plane(1, 0, 0, 1))
			st.add_vertex(v)
	var n := kes.size()
	for i in N:
		for k in n - 1:
			var a := i * n + k
			for q: int in [a, a + 1, a + n, a + 1, a + n + 1, a + n]:
				st.add_index(q)
	st.generate_normals()
	var ag_ := st.commit()
	if (ag_.surface_get_arrays(0)[Mesh.ARRAY_NORMAL] as PackedVector3Array)[(N / 2) * n + 8].y < 0.0:
		ag_ = _ters(ag_)
	var mi := _ekle(ebeveyn, ag_, cukur_malzeme(), "OvaSiper", false)
	mi.position = m
	mi.visibility_range_end = 260.0
	# kişiler: [x (topa göre), yana kayma, bakış (derece, 180 = sur), kalıp, renk]; kalıp 0 mızraklı börk, 1 kürekle kazan, 2 kolları kavuşuk
	var L := [[-23.0, 0.1, 172, 1, "7a6242"], [-21.6, -0.2, 330, 2, "8a3a2c"], [-13.6, -0.1, 188, 0, "3c4a66"], [-12.3, 0.05, 158, 0, "8a3a2c"], [-10.6, 0.2, 262, 1, "7a6242"],
			[2.2, -0.1, 96, 1, "4e5a3c"], [3.9, 0.15, 268, 1, "7a6242"], [6.4, -0.15, 192, 0, "8a3a2c"], [7.5, 0.1, 40, 2, "a08258"], [13.4, -0.1, 175, 0, "3c4a66"]]
	var kalip := [["bork", "spear", ""], ["turban", "tool:shovel", "dig"], ["bork", "", "arms_folded"]]
	var xs := [[], [], []]
	for q: Array in L:
		var s := 0.0
		while s < boy and c.sample_baked(s).x < float(q[0]):
			s += 0.25
		var p := c.sample_baked(s)
		var d := (c.sample_baked(s + 0.3) - c.sample_baked(s - 0.3)).normalized()
		p += Vector3(-d.z, 0, d.x) * float(q[1])
		p.y = float(yuk.call(m.x + p.x, m.z + p.z)) - m.y - (0.10 if q[3] == 1 else 0.42)          # dizine kadar hendeğin dibinde
		xs[q[3]].append([Transform3D(Basis(Vector3.UP, deg_to_rad(q[2])), p), Color(q[4] as String)])
	for q: Array in [[Vector2(-37.2, -45.0), 62, 0, "8a3a2c"], [Vector2(-36.0, -44.3), 245, 2, "3c4a66"]]:       # namlu hattının dışında konuşan ikili
		xs[q[2]].append([Transform3D(Basis(Vector3.UP, deg_to_rad(q[1])), Vector3(q[0].x, float(yuk.call(m.x + q[0].x, m.z + q[0].y)) - m.y, q[0].y)), Color(q[3] as String)])
	for k in 3:
		var tam := Crowd.ottoman(Color("b3262d"), kalip[k][0], kalip[k][1], kalip[k][2])
		var bm := Crowd.mat_for(tam) as BaseMaterial3D
		if bm == null or bm.albedo_texture == null:
			continue
		var ad := "siper_kisi%d" % k
		if not _ag.has(ad):
			_ag[ad] = _seyrelt(tam, 0.115)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _ag[ad]
		mm.instance_count = xs[k].size()
		for i in xs[k].size():
			mm.set_instance_transform(i, xs[k][i][0])
			mm.set_instance_color(i, Color.WHITE)
			var r: Color = xs[k][i][1]
			mm.set_instance_custom_data(i, Color(r.r, r.g, r.b, fmod(0.37 * i + 0.21 * k, 1.0)))
		var mk := MultiMeshInstance3D.new()
		mk.name = "SiperKisi%d" % k
		mk.multimesh = mm
		mk.material_override = _bolluk_mal(bm.albedo_texture)
		mk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mk.visibility_range_end = 260.0
		ebeveyn.add_child(mk)
		mk.position = m


## Mevzi ile sur arasındaki dövülmüş ova: devrilmiş, yarı gömülü sepetler, taş kırığı, düşmüş gülle, kırık kazık (dört çoklu çizim) ve
## surun dibinde, komşu topların üstünde asılı barut dumanı (tek çoklu çizim). Çarpışması yok; oyuncu oraya çıkmaz.
static func _ova_dokuntu(ebeveyn: Node3D, m: Vector3, yuk: Callable, siper := false) -> void:
	var yol := _siper_yol()
	var yb := yol.get_baked_length()
	var r := RandomNumberGenerator.new()
	r.seed = 291453
	# öbek öbek: tek tek serpilmiş görünmesin
	var obek: Array[Vector2] = [Vector2(24, -23), Vector2(-21, -27), Vector2(37, -33), Vector2(17, -36), Vector2(54, -25), Vector2(-43, -25), Vector2(31, -49), Vector2(4, -47), Vector2(66, -45), Vector2(-60, -48)]
	var yig := {}                          # küme → birleşik ağ: yedi çoklu çizim iki çizime iner
	for q: Array in [["bat_sepet", "SepetUzak", 10, 0.85, 1.05], ["bat_depo", "KirintiTasA", 34, 2.2, 4.6], ["bat_depo", "IriGulleB", 11, 0.8, 1.0], ["bat_sepet", "KazikA", 13, 0.8, 1.15],
			["bat_sepet", "Ok", 16, 1.0, 1.25], ["bat_sepet", "Kalas", 14, 0.7, 1.2], ["bat_depo", "KirintiTasB", 60, 4.0, 10.0]]:
		var a := _uzak_ag(q[0], q[1])
		if a == null:
			continue
		var xs: Array[Transform3D] = []
		xs.resize(int(q[2]))
		# siperin sırtına dikilenler: [yol payı, yana kayma, dönüş, eğim]
		var dik: Array = []
		if siper:
			match String(q[1]):
				"SepetUzak":
					for t: float in [0.270, 0.285, 0.405, 0.421, 0.548, 0.563, 0.690, 0.706]:
						dik.append([t, -1.75, r.randf() * TAU, r.randf_range(-0.09, 0.09), 0.55])
				"KazikA":
					for t: float in [0.18, 0.245, 0.375, 0.392, 0.445, 0.525, 0.665, 0.72, 0.785]:
						dik.append([t, -1.0, r.randf() * TAU, r.randf_range(-0.18, 0.18), 0.45])
		for i in dik.size():
			var d := (yol.sample_baked(yb * dik[i][0] + 0.3) - yol.sample_baked(yb * dik[i][0] - 0.3)).normalized()
			var p := yol.sample_baked(yb * dik[i][0]) + Vector3(-d.z, 0, d.x) * float(dik[i][1])
			p.y = float(yuk.call(m.x + p.x, m.z + p.z)) - m.y + float(dik[i][4])
			xs.append(Transform3D(Basis(Vector3.UP, dik[i][2]) * Basis(Vector3.RIGHT, dik[i][3]) * Basis.from_scale(Vector3(0.92, 0.70, 0.92) if q[1] == "SepetUzak" else Vector3.ONE), p))
		for i in int(q[2]):
			var o: Vector2 = obek[(i * 5 + int(q[2])) % obek.size()]
			var p := o + Vector2.from_angle(r.randf() * TAU) * r.randf_range(0.8, 6.5)
			var s := r.randf_range(q[3], q[4])
			var b := Basis(Vector3.UP, r.randf() * TAU)
			if q[1] == "KirintiTasB":          # surdan dökülmüş taş, dibinde öbek öbek
				p = Vector2(-96.0 + 22.0 * float(i % 9) + r.randf_range(-7, 7), r.randf_range(-83, -66))
			if siper:                          # hendeğin ve yığının üstüne düşen, topa doğru kenara çekilir
				var yk := yol.get_closest_point(Vector3(p.x, 0, p.y))
				if Vector2(yk.x, yk.z).distance_to(p) < 4.6:
					p.y = yk.z + 5.0
			var y := float(yuk.call(m.x + p.x, m.z + p.y))
			match String(q[1]):
				"SepetUzak":          # yan yatmış, üçte biri toprakta
					b = b * Basis(Vector3.RIGHT, r.randf_range(1.2, 1.75) if i % 4 else r.randf_range(0.2, 0.45))
					y += 0.38 if i % 4 else -0.35
				"KazikA":
					b = b * Basis(Vector3.RIGHT, r.randf_range(0.2, 1.1))
				"IriGulleB":
					y -= r.randf_range(0.08, 0.28)
				"Kalas":
					b = b * Basis(Vector3.RIGHT, r.randf_range(-0.08, 0.10))
					y += 0.02
				"Ok":          # surdan atılmış oklar: hepsi mevziye doğru yatık saplı
					b = Basis(Vector3.UP, r.randf_range(-0.5, 0.5)) * Basis(Vector3.RIGHT, r.randf_range(-0.9, -0.4))
			xs[i] = Transform3D(b.scaled(Vector3.ONE * s), Vector3(p.x, y - m.y, p.y))
		if not yig.has(q[0]):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			yig[q[0]] = st
		for x: Transform3D in xs:
			(yig[q[0]] as SurfaceTool).append_from(a, 0, x)
	for k: String in yig:
		var mi := _ekle(ebeveyn, (yig[k] as SurfaceTool).commit(), malzeme(k), "OvaDokuntu_" + k)
		mi.visibility_range_end = 260.0
		mi.position = m
	# asılı duman
	var dm := MultiMesh.new()
	dm.transform_format = MultiMesh.TRANSFORM_3D
	dm.use_custom_data = true
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE
	dm.mesh = qm
	dm.instance_count = 24 if siper else 22
	if siper:                              # siperin üstünde alçak toz: iki yassı öbek, nişan hattının altında
		for q: Array in [[22, Vector3(-11.0, 1.9, -40.5), Vector3(11, 5.2, 1), 0.36], [23, Vector3(5.5, 1.8, -41.0), Vector3(9, 4.6, 1), 0.32]]:
			dm.set_instance_transform(q[0], Transform3D(Basis.from_scale(q[2]), (q[1] as Vector3) + Vector3(0, float(yuk.call(m.x + q[1].x, m.z + q[1].z)) - m.y, 0)))
			dm.set_instance_custom_data(q[0], Color(float(q[0] % 4), 0.3 * (q[0] - 21), q[3], 1.0))
	for i in 22:
		var p := Vector2(r.randf_range(-120, 150), r.randf_range(-104, -62))
		if i < 8:
			p = Vector2(-38.0 - 13.0 * (i / 2), r.randf_range(-14, -4)) if i % 2 else Vector2(38.0 + 13.0 * (i / 2), r.randf_range(-14, -4))
		var en := r.randf_range(12, 24)         # yassı şeritler surun dibini cetvelle siliyordu: daha az, daha topak
		dm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(en, en * r.randf_range(0.50, 0.75), 1) if i < 16 else Vector3.ZERO.max(Vector3.ONE * 0.001)), Vector3(p.x, float(yuk.call(m.x + p.x, m.z + p.y)) - m.y + r.randf_range(1.6, 4.2), p.y)))
		dm.set_instance_custom_data(i, Color(float(i % 4), r.randf(), r.randf_range(0.08, 0.17), 0))
	var di := MultiMeshInstance3D.new()
	di.name = "AsiliDuman"
	di.multimesh = dm
	di.material_override = _asili_mal()
	di.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	di.custom_aabb = AABB(Vector3(-150, -12, -130), Vector3(330, 40, 140))
	ebeveyn.add_child(di)
	di.position = m


static func _asili_mal() -> ShaderMaterial:
	if not _mal.has("asili"):
		var s := Shader.new()
		s.code = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://scripts/shaders/isik.gdshaderinc"
uniform sampler2D renk : source_color, filter_linear_mipmap;
varying vec4 ek;
varying float uz;
void vertex() {
	ek = INSTANCE_CUSTOM;
	vec3 o = MODEL_MATRIX[3].xyz + vec3(sin(TIME * 0.05 + ek.y * 6.3) * 2.5, 0.0, 0.0);
	vec3 sag = normalize(cross(vec3(0.0, 1.0, 0.0), normalize(CAMERA_POSITION_WORLD - o)));
	vec3 w = o + sag * VERTEX.x * length(MODEL_MATRIX[0].xyz) + vec3(0.0, VERTEX.y * length(MODEL_MATRIX[1].xyz), 0.0);
	uz = distance(w, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(w, 1.0));
}
void fragment() {
	vec2 k = vec2(mod(ek.x, 2.0), floor(ek.x * 0.5));
	float a = textureLod(renk, (clamp(UV, 0.06, 0.94) + k) * 0.5, 3.5).a;
	vec2 c = abs(UV - 0.5) * 2.0;
	a *= mix(1.0 - smoothstep(0.25, 1.0, length(UV - 0.5) * 2.0), (1.0 - smoothstep(0.55, 1.0, c.x)) * (1.0 - smoothstep(0.5, 1.0, c.y)), ek.w);
	float gc = clamp((is_t0.y - 1.0) * 4.0, 0.0, 1.0);          // gece: kendi ışığı yok, sisin renginde ince bir perde
	vec3 toz = mix(vec3(1.0), vec3(1.30, 1.06, 0.76), ek.w);          // w: toprak tozu, 0: barut
	ALBEDO = cik(mix((is_ust.rgb * 0.95 + is_alt.rgb * 0.35) * toz, is_sis.rgb * 0.75, gc) * is_t0.x);
	ALPHA = a * ek.z * smoothstep(14.0, 34.0, uz) * mix(1.0, 0.45, gc);
}
"""
		var m := ShaderMaterial.new()
		m.shader = s
		m.set_shader_parameter("renk", load(YOL + "bat_duman.webp"))
		m.render_priority = 1
		_mal["asili"] = m
	return _mal["asili"]


## Çukurun malzemesi: mevzinin toprağı, dünya koordinatında; köşe rengi dibi koyultur
static func cukur_malzeme() -> ShaderMaterial:
	if not _mal.has("cukur"):
		var m := _yer_turev("cukur", yer_malzeme(false, true), 0.0)
		var s := Shader.new()
		var k := m.shader.code
		k = k.replace("yp = VERTEX; yny = NORMAL;", "yp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; yny = normalize(mat3(MODEL_MATRIX) * NORMAL);")
		k = k.replace("vec3 a0 = yr * ton;", "vec3 a0 = min(yr * ton * COLOR.rgb * 1.55, vec3(1.0));")
		k = k.replace("smoothstep(0.0, 16.0, length(bd)) * 0.25", "0.0").replace("bulut_pay(yp.xz)", "bulut_pay(yp.xz - merkez)")          # konumu dünyada: bulut gölgesi mevziye göre
		s.code = k
		m.shader = s
	return _mal["cukur"]


## Gediğin ve hendeğin moloz yığını (sur_gorunus'un döküm toprağı) ovadan düz gri çadır gibi okunuyordu: aynı toprağın iri taşlısı
static func moloz_malzeme() -> ShaderMaterial:
	if not _mal.has("moloz"):
		var m := _yer_turev("moloz", yer_malzeme(false, true), 0.0)
		var s := Shader.new()
		s.code = cukur_malzeme().shader.code.replace("COLOR.rgb * 1.55", "vec3(0.92, 0.86, 0.76)")
		# yüzleri geniş düz üçgenlerdi, çadır gibi okunuyordu: normal yukarı yatırılıp öbek öbek kırılır
		s.code = s.code.replace("yny = normalize(mat3(MODEL_MATRIX) * NORMAL);",
			"yny = normalize(mat3(MODEL_MATRIX) * NORMAL); NORMAL = normalize(NORMAL * 0.55 + inverse(mat3(MODEL_MATRIX)) * (vec3(0.0, 0.62, 0.0) + 0.34 * vec3(sin(yp.x * 0.9 + yp.y * 1.7), 0.0, sin(yp.z * 1.1 + yp.x * 0.6))));")
		m.shader = s
		m.set_shader_parameter("boya", _tek_renk(Color(0.0, 0.92, 0.56)))
	return _mal["moloz"]


static func ova_malzeme() -> ShaderMaterial:
	if not _mal.has("ova"):
		var m := _yer_turev("ova", yer_malzeme(true, true), 1.0)
		m.set_shader_parameter("maske", load(YOL + "bat_ova_maske.png"))
		m.set_shader_parameter("boya", load(YOL + "bat_ova_boya.jpg"))
		m.set_shader_parameter("alan", Vector4(OVA.position.x, OVA.position.y, OVA.size.x, OVA.size.y))
		m.set_shader_parameter("yesil", 1.0)
		m.render_priority = -2
	return _mal["ova"]


static func _tek_renk(r: Color) -> ImageTexture:
	var im := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	im.fill(r)
	return ImageTexture.create_from_image(im)


## Kuşatma hattının toprak seti (siege_field._trench'in düz prizması yerine): x boyunca, sırtı dalgalı, uçları sönen yığın.
## `m` orta hat, `boy` x boyu; ova düzeyinde (y 0) oturur.
static func toprak_set(ebeveyn: Node3D, m: Vector3, boy: float) -> void:
	var g := FastNoiseLite.new()
	g.seed = 1453
	g.frequency = 0.13
	var kes := [-3.1, -2.2, -1.35, -0.55, 0.25, 1.1, 2.1, 3.0]
	var yuk := [-0.08, 0.42, 1.12, 1.58, 1.60, 1.10, 0.40, -0.08]
	var x0 := m.x - boy * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var say := 0
	var x := 0.0
	while true:
		var wx := x0 + x
		var uc := smoothstep(-0.2, 3.4, minf(x, boy - x) + g.get_noise_2d(wx * 1.7, 50.0) * 0.8)
		for k in kes.size():
			var z: float = kes[k] * (0.55 + 0.45 * uc) + g.get_noise_2d(wx, 9.0 + k * 3.0) * 0.55
			var y: float = maxf(yuk[k], 0.0) * uc * (1.0 + g.get_noise_2d(wx * 0.8, 77.0) * 0.55) + g.get_noise_2d(wx * 2.3, z * 2.3) * 0.22 * uc
			st.add_vertex(Vector3(wx, m.y + (y if yuk[k] > 0.0 else -0.08), m.z + z))
		say += 1
		if x >= boy:
			break
		x = minf(x + (0.85 if absf(wx - 9.0) < 90.0 else 4.0), boy)
	var n := kes.size()
	for i in say - 1:
		for k in n - 1:
			var a := i * n + k
			for q: int in [a, a + n, a + 1, a + 1, a + n, a + n + 1]:
				st.add_index(q)
	st.generate_normals()
	_ekle(ebeveyn, st.commit(), yer_malzeme(false, true), "ToprakSet", absf(m.x) - boy * 0.5 < 90.0)


## Uzak ateşlerin ve topların dumanı: düz küreler yerine gürültüden dokulu yumuşak öbekler (hız, ömür ve renk aynı)
static func duman_giydir(kok: Node) -> void:
	if not var_mi() or not ResourceLoader.exists(YOL + "bat_duman.webp"):
		return
	for n in kok.find_children("*", "CPUParticles3D", true, false):
		var p := n as CPUParticles3D
		var s := p.mesh as SphereMesh
		if s == null or not (s.material is StandardMaterial3D):
			continue
		var m := StandardMaterial3D.new()
		m.albedo_color = (s.material as StandardMaterial3D).albedo_color
		m.albedo_texture = load(YOL + "bat_duman.webp")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.particles_anim_h_frames = 2
		m.particles_anim_v_frames = 2
		m.particles_anim_loop = false
		var q := QuadMesh.new()
		q.size = Vector2.ONE * s.radius * 3.4
		q.material = m
		p.mesh = q
		p.anim_offset_min = 0.0
		p.anim_offset_max = 0.99
		p.angle_min = -40.0
		p.angle_max = 40.0
		var r := Gradient.new()
		r.set_color(0, Color(1, 1, 1, 0))
		r.set_color(1, Color(1, 1, 1, 0))
		r.add_point(0.12, Color(1, 1, 1, 1))
		r.add_point(0.55, Color(1, 1, 1, 0.75))
		p.color_ramp = r


const KOD_YER_UST := """uniform sampler2DArray katman : source_color, filter_linear_mipmap_anisotropic, repeat_enable;      // 0 çiğnenmiş, 1 çamur, 2 kuru ot, 3 toprak; A yükseklik
uniform sampler2DArray katman_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D maske : filter_linear_mipmap_anisotropic, repeat_disable;     // R kuytu, G çamur, B saman, A is
uniform sampler2D iz : filter_linear_mipmap_anisotropic, repeat_disable;        // R,G eğim (x, z), B yükseklik; orta bölge
uniform sampler2D iz_d : filter_linear_mipmap_anisotropic, repeat_disable;      // aynısı, bütün mevzi
uniform vec4 alan_iz = vec4(-9.0, -7.6, 20.0, 20.0);
uniform sampler2D boya : filter_linear_mipmap_anisotropic, repeat_disable;      // R ezilmiş toprak, G iri taş, B ton
uniform vec4 alan;
uniform float kabarti = 1.0;
uniform float kip = 0.0;             // 0 mevzi, 1 ova, 2 diplerdeki yığın (köşe rengi: R kuytu, G taş, B ton)
varying vec3 yp;
varying vec3 yny;
varying vec3 ybk;
void vertex() { yp = VERTEX; yny = NORMAL; ybk = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz - VERTEX; }
"""
const KOD_YER := """uniform float yesil = 0.0;       // çiğnenmeyen yerde taze bahar otu (yalnız mevzi ve ova; dünya konumlu türevlerde yok)
uniform sampler2D ot_m : filter_linear_mipmap, repeat_disable;
uniform vec2 siper_n[8];         // ovadaki siperin köşeleri: iki yanı çiğnenmiş
float hs1(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float ot_payi(vec2 q, vec4 m, vec3 b, float l1, float l3) {
	float y;
	if (kip > 0.5) {
		y = smoothstep(0.16, 0.52, m.b + (l1 - 0.5) * 0.30);
		float ds = 99.0;
		for (int i = 0; i < 7; i++) {
			vec2 a = siper_n[i], e = siper_n[i + 1] - a, w = q - a;
			ds = min(ds, length(w - e * clamp(dot(w, e) / max(dot(e, e), 0.001), 0.0, 1.0)));
		}
		y *= smoothstep(3.0, 6.5, ds + (l1 - 0.5) * 2.5);
	} else {
		y = texture(ot_m, (q - alan.xy) / alan.zw).r;          // pişmiş ot haritası: saplar da aynı yerlere dikili (bat_toprak · Ot)
	}
	return y * (1.0 - smoothstep(0.25, 0.75, b.r) * 0.92) * (1.0 - clamp(m.g * 1.4, 0.0, 1.0)) * (1.0 - clamp(m.a * 1.5, 0.0, 1.0));
}
// Ot öbekleri: her gözde bir öbek, yaprakları ortadan dışa açılır; dibi koyu, ucu açık. x örtme, y dip-uç, z öbeğin rengi, w güneş yanı
vec4 obek_ot(vec2 q, float hc, float pay, float px) {
	vec4 s = vec4(0.0);
	float us = -1.0;
	vec2 h = floor(q / hc - 0.5);
	for (int j = 0; j < 2; j++) { for (int i = 0; i < 2; i++) {
		vec2 c = h + vec2(float(i), float(j));
		float r1 = hs1(c), r2 = hs1(c + 17.3);
		if (r1 > pay * 1.3) { continue; }
		vec2 d = q / hc - c - 0.5 - (vec2(hs1(c + 5.1), hs1(c + 9.7)) - 0.5) * 0.55;
		float R = mix(0.40, 0.72, r2) * (0.55 + 0.45 * pay);
		float ds = length(d) / R;
		if (ds > 1.0) { continue; }
		float say = 15.0 + floor(r2 * 8.0);                                  // sap sayısı; her sapın boyu ayrı
		float ac = (atan(d.y, d.x) / 6.2831853 + 0.5) * say + ds * mix(-0.8, 0.8, r1);
		float yp_ = 1.0 - abs(fract(ac) - 0.5) * 2.0;
		float sb = mix(0.45, 1.0, hs1(vec2(mod(floor(ac), say), r1 * 91.0)));
		float aa = clamp(px / (hc * R), 0.05, 0.6);
		float k = 1.0 - smoothstep(-aa, aa, ds - sb * mix(0.35, 1.0, smoothstep(0.0, 0.9, yp_)));
		float yk = (1.0 - ds) + r2 * 0.35;
		if (k > 0.02 && yk > us) { us = yk; s = vec4(max(k, s.x), clamp(ds * 0.80 + 0.30 * yp_ + 0.25 * sb - 0.22, 0.0, 1.0), r2, dot(d / R, vec2(-0.64, 0.77))); }
	} }
	return s;
}
float leke(vec2 p, float kt) { return clamp((textureLod(katman, vec3(p, kt), 5.0).a - 0.47) * 4.2 + 0.5, 0.0, 1.0); }
void ornek(vec2 p, float k, float w, out vec4 c, out vec2 n) {
	const mat2 D = mat2(vec2(0.7986, 0.6018), vec2(-0.6018, 0.7986));
	vec2 q = D * p;
	vec3 u1 = vec3(p / 2.1, k), u2 = vec3(q / 2.7 + 0.37, k);
	const float NET = -0.60;                 // yatık bakışta doku erken küçülüp taşları yana sürülmüş gibi bulandırıyordu
	vec4 c1 = texture(katman, u1, NET), c2 = texture(katman, u2, NET);
	w = smoothstep(0.32, 0.68, w + (c2.a - c1.a) * 0.55 * (1.0 - abs(w * 2.0 - 1.0)));      // iki örnek yükseklikle ayrılır, ortalamada erimez
	c = mix(c1, c2, w);
	vec2 n1 = texture(katman_n, u1, NET).rg * 2.0 - 1.0;
	vec2 n2 = texture(katman_n, u2, NET).rg * 2.0 - 1.0;
	n2 = vec2(D[0][0] * n2.x - D[0][1] * n2.y, -D[1][0] * n2.x + D[1][1] * n2.y);
	n = mix(n1, n2, w);
}
vec3 izal(vec2 q) {
	vec3 a = texture(iz_d, (q - alan.xy) / alan.zw).rgb;
	vec2 v = (q - alan_iz.xy) / alan_iz.zw;
	float k = smoothstep(0.0, 0.03, min(min(v.x, v.y), min(1.0 - v.x, 1.0 - v.y)));
	return kip > 0.5 && kip < 1.5 ? a : mix(a, texture(iz, v).rgb, k);
}
float parlak(vec3 c) { return dot(c, vec3(0.30, 0.59, 0.11)); }
void yer(vec4 renk_k, out vec3 o, out vec3 r, out vec3 n, out float al) {
	vec2 kay = vec2(0.0);
	if (kip < 0.5) {                             // iz ve topak gerçekten çukur/tümsek dursun: yükseklik haritasıyla kaydırma (paralaks)
		vec2 yat = ybk.xz / max(ybk.y, length(ybk.xz) * 0.35) * 0.075 * smoothstep(14.0, 5.0, length(ybk));
		kay = yat * (izal(yp.xz).b - 0.5);
		kay = yat * (izal(yp.xz + kay).b - 0.5);
	}
	vec2 u = (yp.xz + kay - alan.xy) / alan.zw;
	vec2 p = yp.xz + kay - yny.xz * yp.y * 1.15;       // dik yamaçta doku uzamasın: yükseklik yamaç boyunca açılır
	vec4 m = texture(maske, u);
	vec3 z = mix(izal(yp.xz + kay), vec3(0.5), kip > 1.5 ? smoothstep(0.005, 0.045, yp.y) : 0.0);       // yığının sırtına alttaki yerin izi çizilmez
	vec3 b = texture(boya, u).rgb;
	if (kip < 0.5) {          // iş yolu: ön topraktan güllelere, oradan kuyruğa çiğnenmiş, taşsız, açık şerit; göz topa buradan gider
		vec2 s1 = p - vec2(10.6, 3.2), e1 = vec2(-4.4, -1.7), s2 = p - vec2(6.2, 1.5), e2 = vec2(-3.0, 0.9), s3 = p - vec2(3.2, 2.4), e3 = vec2(0.2, 6.4);
		float yd = min(min(length(s1 - e1 * clamp(dot(s1, e1) / dot(e1, e1), 0.0, 1.0)), length(s2 - e2 * clamp(dot(s2, e2) / dot(e2, e2), 0.0, 1.0))), length(s3 - e3 * clamp(dot(s3, e3) / dot(e3, e3), 0.0, 1.0)));
		float yl = 1.0 - smoothstep(0.45, 1.55, yd + (leke(p / 3.1 + 0.4, 2.0) - 0.5) * 1.1);
		b.r = max(b.r, yl * 0.88); b.g *= 1.0 - yl; m.b *= 1.0 - yl;
	}
	b.b = mix(b.b, textureLod(boya, u, 3.6).b, 0.85);          // tonun kesik kenarı gölgenin içinde ayrı bir leke gibi okunuyordu
	float l1 = leke(p / 9.7, 0.0), l2 = leke(p / 4.3 + 0.21, 2.0), l3 = leke(p / 23.0 + 0.6, 1.0);
	float w = smoothstep(0.35, 0.65, leke(p / 6.1 + 0.77, 3.0));
	float yam = smoothstep(0.90, 0.72, yny.y);
	vec4 c, t; vec2 nn, tn;
	// 1. ince çakıllı toprak; diplerde, sette ve öbek öbek açıklıkta iri taşlı toprak
	ornek(p, 0.0, w, c, nn);
	ornek(p * 0.85, 3.0, w, t, tn);
	float k = smoothstep(0.36, 0.64, max(b.g, max(yam, 0.50 * l3)) + (t.a - c.a) * 0.45);
	c = mix(c, t, k); nn = mix(nn, tn * 1.25, k);
	// 2. ezilmiş toprak: çakılı gömülmüş, sıkışmış, çatlaklı
	ornek(p * 0.80, 1.0, w, t, tn);
	k = smoothstep(0.32, 0.68, b.r * 1.08 + (0.5 - c.a) * 0.50) * (1.0 - yam);
	c.rgb = mix(c.rgb, t.rgb * vec3(1.74, 1.57, 1.37), k * 0.86); c.a = mix(c.a, 0.31 + 0.32 * t.a, k * 0.75); nn = mix(nn, tn * 1.1, k * 0.85);
	c.rgb = mix(parlak(c.rgb) * vec3(1.05, 1.0, 0.93), c.rgb, 0.66);
	c.rgb *= mix(0.74, 1.05, smoothstep(0.26, 0.66, c.a));      // taş ve kesek araları koyu: doku uzaktan da taneli okunsun
	float pt = smoothstep(0.50, 0.63, parlak(c.rgb)) * (1.0 - smoothstep(0.30, 0.55, m.b) * 0.5);
	float pk = max(smoothstep(0.52, 0.66, leke(p / 2.6 + 0.9, 1.0)), max(smoothstep(0.55, 0.95, 4.0 * b.r * (1.0 - b.r)), 1.0 - smoothstep(0.55, 0.92, m.r)));
	c.rgb *= mix(1.0, mix(0.62, 0.78, pk), pt);
	// 3. büyük biçimler: boyanmış ton
	float kn = kip > 1.5 ? max(smoothstep(0.10, 0.85, renk_k.a), smoothstep(0.045, 0.062, yp.y)) : 0.0;      // yığın kenarı zeminin tonunu ve kuytusunu alır, dibi keskin çizgiyle bitmez
	// (gölge açık yoldan koyu toprağa geçerken ucu yanık leke gibi okunuyordu: ton aralığı dar, ayrım renkte)
	c.rgb *= mix(0.60, 1.03, kip > 1.5 ? mix(b.b, max(b.b, renk_k.b * 0.92), kn) : b.b) * (0.95 + 0.10 * l1);
	c.rgb *= mix(vec3(0.95, 1.00, 1.07), vec3(1.06, 0.99, 0.90), smoothstep(0.30, 0.70, l2 * 0.5 + l3 * 0.5));
	// 4. kuru ot, saman: maske + setin sırtı
	ornek(p, 2.0, 1.0 - w, t, tn);
	k = smoothstep(0.40, 0.86, max(m.b, smoothstep(0.5, 1.3, yp.y) * (l2 * 1.1 - 0.1) * (1.0 - kip)) * 0.95 + (t.a - 0.5) * 1.05);
	t.rgb = mix(parlak(t.rgb) * vec3(1.13, 0.99, 0.78), t.rgb, 0.62) * mix(0.60, 0.98, b.b);
	c = mix(c, t, k * 0.80); nn = mix(nn, tn, k * 0.86);
	// 4b. çiğnenmeyen yerde nisan otu, içinde tek tük gelincik ve papatya
	if (yesil > 0.0) {
		float ye = ot_payi(yp.xz, m, b, l1, l3) * yesil;
		float px = length(ybk) * 0.0011, hg = kip > 0.5 ? 0.62 : 0.15;
		vec4 o1 = obek_ot(yp.xz, hg, smoothstep(0.10, 0.85, ye), px);
		vec4 o2 = obek_ot(mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * yp.xz + 3.7, hg * 1.7, smoothstep(0.22, 0.95, ye) * 0.85, px);
		vec4 ob = o2.x > 0.5 ? o2 : o1;
		float uzk = smoothstep(0.30, 0.95, px / (hg * 0.5));                  // öbek pikselden küçülünce ortalaması
		c.rgb *= mix(vec3(1.0), vec3(0.66, 0.68, 0.56), smoothstep(0.15, 0.75, ye) * 0.75);      // otun dibi nemli ve koyu
		k = mix(max(o1.x, o2.x), smoothstep(0.10, 0.80, ye) * 0.78, uzk);
		float kc = mix(ob.y, 0.52, uzk);
		vec3 y1 = mix(vec3(0.105, 0.120, 0.055), vec3(0.365, 0.395, 0.190), kc) * (0.92 + 0.22 * ob.w * (1.0 - uzk));
		y1 = mix(y1, vec3(0.470, 0.415, 0.250) * (0.40 + 0.75 * kc), 0.55 * smoothstep(0.35, 0.85, mix(ob.z, l2, 0.5)));      // kimi öbek kurumuş
		vec2 hc = floor(yp.xz / 0.46);
		float hh = hs1(hc);
		float cd = length(yp.xz / 0.46 - hc - 0.25 - 0.5 * vec2(hs1(hc + 7.3), hs1(hc + 19.1))) * 0.46;
		float cb = max(0.020, px * 0.95);
		float ck = (1.0 - smoothstep(cb * 0.75, cb * 1.25, cd)) * step(0.72 - 0.34 * smoothstep(0.45, 0.75, l2), hh) * smoothstep(0.55, 0.85, k) * smoothstep(0.42, 0.62, l2 * 0.6 + l3 * 0.4) * (1.0 - smoothstep(0.018, 0.045, px));          // uzakta tek piksellik beyaz benek olmasın
		y1 = mix(y1, fract(hh * 37.0) > 0.42 ? vec3(0.78, 0.17, 0.09) : (fract(hh * 91.0) > 0.5 ? vec3(0.86, 0.72, 0.22) : vec3(0.88, 0.86, 0.78)), is_t0.y > 1.001 ? 0.0 : ck);
		y1 = is_t0.y > 1.001 ? mix(vec3(parlak(y1)), y1, 0.45) * 0.80 : y1;
		c.rgb = mix(c.rgb, y1, k * 0.94); nn = mix(nn, tn * 1.2, k);
	}
	// 5. çamur ve iz dibi
	ornek(p, 1.0, w, t, tn);
	k = smoothstep(0.30, 0.70, m.g * 1.02 + (0.5 - c.a) * 0.45);
	c.rgb = mix(c.rgb, t.rgb * 0.92, k * 0.88); nn = mix(nn, tn * 0.8, k * 0.85);
	float islak = smoothstep(0.62, 0.92, m.g + (0.5 - z.b) * 0.5);
	c.rgb *= 1.0 - 0.34 * islak;
	// 6. is, barut, kül
	k = clamp(m.a * 1.12 + (c.a - 0.55) * 0.9 * step(0.03, m.a), 0.0, 1.0) * (kip > 0.5 && kip < 1.5 ? 1.0 : mix(0.55, 1.0, smoothstep(0.30, 0.65, leke(p / 1.7 + 0.31, 0.0))));
	c.rgb = mix(c.rgb, vec3(0.175, 0.138, 0.108) * (0.62 + 0.9 * c.a), k * 0.60);
	// yükseklik: iz dibi koyu, sırtı tozlu açık
	// (yalnız yerel kabartı: geniş çukurluk renge ve kuytuya binince gölgenin yarısı iki kat koyu çıkıyordu)
	float zy = kip > 0.5 && kip < 1.5 ? z.b : 0.5 + z.b - mix(textureLod(iz_d, u, 4.5).b, 0.5, kip > 1.5 ? smoothstep(0.005, 0.045, yp.y) : 0.0);
	c.rgb *= 0.78 + 0.44 * smoothstep(0.18, 0.82, zy);
	vec2 e = nn * mix(1.0, 0.18, islak) + vec2(z.r, 1.0 - z.g) * 2.0 - vec2(1.0);
	e *= kabarti;                              // alçak akşam güneşi pütürü abartıp yeri ıslak çamura çeviriyordu
	n = vec3(clamp(e, vec2(-0.93), vec2(0.93)) * 0.5 + 0.5, 1.0);
	// kuytu: yığının kendi köşe koyuluğu (kip 2) ya da pişmiş maske; dipte hızla koyulur
	float kut = kip > 1.5 ? mix(m.r, max(renk_k.r, m.r) * mix(0.55, 1.0, renk_k.r), kn) : m.r;
	kut = smoothstep(0.02, 0.80, kut);
	if (kip > 1.5) {                           // yığındaki taşlar
		vec3 ts = mix(vec3(0.27, 0.235, 0.195), vec3(0.45, 0.405, 0.345), renk_k.b) * (0.80 + 0.40 * c.a);
		c.rgb = mix(c.rgb, ts, renk_k.g * 0.88);
	}
	// düz yer göğün tamamını görür: gölgesi güneşlisinin dörtte-altıda biri
	o = vec3(mix(0.30, 1.0, kut) * mix(0.58, 1.0, smoothstep(0.15, 0.62, c.a)) * (is_t0.y < 1.001 ? 1.75 : 1.0), mix(0.94, 0.74, islak), 0.0);
	r = c.rgb * mix(0.66, 1.0, kut) * (is_t0.y < 1.001 ? 0.96 : 1.0);          // güneşli toprak tunçtan parlaktı
	vec2 q = yp.xz;
	float dk = min(min(q.x - alan.x, alan.x + alan.z - q.x), min(q.y - alan.y, alan.y + alan.w - q.y));
	if (kip > 0.5 && kip < 1.5) {              // ova: 34 m'lik geniş, yama yama kenar
		al = smoothstep(0.12, 0.95, dk / 34.0 + (l3 - 0.5) * 0.55 + (l1 - 0.5) * 0.35 + (c.a - 0.5) * 0.55 - 0.05);
		vec2 ic = min(q + vec2(17.0, 15.0), vec2(17.0, 19.0) - q);      // mevzinin kendi zemini üstte kalsın: kenarında çapraz geçiş
		al *= 1.0 - smoothstep(0.4, 2.8, min(ic.x, ic.y) + (l1 - 0.5) * 1.6 + (c.a - 0.5) * 1.2);
		al *= smoothstep(0.0, 6.0, dk) * mix(0.74, 1.0, smoothstep(0.30, 0.62, l3 * 0.6 + l1 * 0.5 + m.a));
	} else {
		al = smoothstep(0.12, 0.95, dk / 3.4 + (l3 - 0.5) * 0.55 + (l1 - 0.5) * 0.35 + (c.a - 0.5) * 0.55 - 0.05);
		al = max(al, smoothstep(0.03, 0.22, yp.y)) * smoothstep(0.0, 0.6, dk);
		if (kip > 1.5) { 
			float us = smoothstep(0.050, 0.068, yp.y);          // kalasın üstü: kenar kırıntılı ve net; yerde: yumuşak erir
			float ka = renk_k.a + (c.a - 0.45) * mix(0.55, 2.6, us) * (1.0 - renk_k.a);
			al *= smoothstep(mix(0.02, 0.30, us), mix(0.50, 0.42, us), ka);
		 }
	}
}
"""


# ---------------------------------------------------------------- uzaktaki bölükler

## Donmuş bölük tek kalıp kırmızı durmasın: her adamın kaftanı kendi renginde (pişmiş dokunun kırmızısı değişir, ten ve başlık kalır),
## boyu ve durduğu yer biraz oynar. `dugum`: Crowd.place'in döndürdükleri; `ana`: bölüğün rengi (yarısı o renkte).
static func bolluk_giydir(dugum: Array, ana: Color) -> void:
	if not var_mi() or OS.has_environment("GDERI_ISIK0"):
		return
	var r := RandomNumberGenerator.new()
	r.seed = ana.to_rgba32()
	var ek: Array[Color] = [Color("8a3a2c"), Color("6e2a26"), Color("7a6242"), Color("4e5a3c"), Color("3c4a66"), Color("a08258")]
	for n in dugum:
		var mi := n as MultiMeshInstance3D
		if mi == null or mi.visibility_range_begin > 0.0 or not (mi.material_override is BaseMaterial3D or mi.material_override is ShaderMaterial):
			continue
		var dok: Texture2D = (mi.material_override as BaseMaterial3D).albedo_texture if mi.material_override is BaseMaterial3D else null
		if dok == null:
			continue
		var xs: Array = mi.get_meta("xforms", [])
		var mm := mi.multimesh
		if xs.size() != mm.instance_count:
			continue
		mm.instance_count = 0
		mm.use_colors = true          # renk örneği yazılmazsa Compatibility köşe rengini sıfırla çarpıyor (simsiyah)
		mm.use_custom_data = true
		mm.instance_count = xs.size()
		for i in xs.size():
			var x: Transform3D = xs[i]
			x.basis = x.basis * Basis(Vector3.UP, r.randf_range(-0.35, 0.35) + (r.randf_range(0.7, 2.6) * signf(r.randf() - 0.5) if r.randf() < 0.14 else 0.0)) * Basis.from_scale(Vector3.ONE * r.randf_range(0.94, 1.05))
			x.origin += Vector3(r.randf_range(-0.42, 0.42), 0, r.randf_range(-0.42, 0.42))
			if r.randf() < 0.10:                 # safta boş yerler
				x.basis = Basis.from_scale(Vector3.ONE * 0.0001)
			mm.set_instance_transform(i, x)
			var c := (ana if r.randf() < 0.36 else ek[r.randi() % ek.size()]).lerp(Color("77695a"), r.randf_range(0.05, 0.30))
			mm.set_instance_color(i, Color.WHITE)
			c = c.darkened(r.randf_range(0.0, 0.22))
			mm.set_instance_custom_data(i, Color(c.r, c.g, c.b, r.randf()))
		mi.material_override = _bolluk_mal(dok)
		# gerçek gölgenin menzili (45-70 m) bölüğe yetmiyordu, adamlar yere basmıyor gibiydi: güneş yönünde yatan leke. Yönü ve gücü Kok verir
		var gm := MultiMesh.new()
		gm.transform_format = MultiMesh.TRANSFORM_3D
		gm.mesh = QuadMesh.new()
		gm.instance_count = xs.size()
		for i in xs.size():
			var x := mm.get_instance_transform(i)
			gm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(x.basis.y.length(), 0.0001)), x.origin))
		var gi := MultiMeshInstance3D.new()
		gi.name = "YerGolge"
		gi.multimesh = gm
		gi.material_override = _yergolge_mal()
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gi.extra_cull_margin = 4.0
		gi.visibility_range_end = mi.visibility_range_end
		gi.add_to_group("b40_yergolge")
		mi.add_child(gi)


## Surun üstüne ikinci geçiş (yalnız bu dört bölümde sur taşının `next_pass`'i): güneş almayan yüz soğuk ve koyu, güneşli yüz ılık;
## kuleler duvara gölge düşürür (gölge haritasının menzili 45-70 m, sur 130 m ötede: ışın kule kutularına burada çarptırılır); dip
## kırılır; tuğla kuşağı 200 m'den sonra taşın ortalamasına yaklaşır. Sur dosyaları değişmez.
static func sur_golge_mal() -> ShaderMaterial:
	if not _mal.has("surgolge"):
		var s := Shader.new()
		s.code = """shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://scripts/shaders/isik.gdshaderinc"
uniform vec3 gunes = vec3(-0.70, 0.56, 0.44);      // güneşe doğru (dünya)
uniform vec4 kule[24];                              // x0, x1, ön yüz z, tepe y
uniform float arka[24];                             // kulenin çıktığı duvarın ön yüzü (z)
uniform int adet = 0;
uniform float guc = 0.0;
uniform vec4 sis = vec4(0.0);                       // sahnenin o anki pusu (doğrusal renk, yoğunluk)
uniform float dip = 0.0;                            // ovanın yüksekliği
uniform vec4 golge_r : source_color = vec4(0.30, 0.34, 0.42, 1.0);      // Compatibility bunu sRGB bırakır: dog() ile çevrilir
uniform vec4 isik_r : source_color = vec4(0.80, 0.74, 0.64, 1.0);
uniform vec3 isik_k = vec3(1.0);                     // lekelerin aldığı güneş (doğrusal)
uniform float yara = 0.0;                           // top yaraları: 11-12 Nisan'da (28o) sur henüz sağlam
uniform float orta_x = 0.0;
""" + KOD_BULUT + """
varying vec3 dp;
varying vec3 dn;
void vertex() {
	dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
float hs(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float gu(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hs(i), hs(i + vec2(1.0, 0.0)), f.x), mix(hs(i + vec2(0.0, 1.0)), hs(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec3 n = normalize(dn);
	float uz = distance(dp, CAMERA_POSITION_WORLD);
	// taş: büyük lekeler (sarı kireç taşı, koyu yama) ve sıra sıra blokların ton farkı; yakında surun kendi dokusu okunur
	float u = dp.x + dp.z, y = dp.y - dip;
	float dk = 1.0 - smoothstep(0.35, 0.60, abs(n.y));
	float lk = gu(vec2(u / 9.5, y / 7.5)) * 0.55 + gu(vec2(u / 3.6, y / 3.1) + 7.0) * 0.45;
	float sr = floor(y / 0.60);
	float bl = hs(vec2(floor(u / 1.12 + hs(vec2(sr, 3.0)) * 5.0), sr));
	// tuğlayla onarılmış yamalar: kenarı taş taş kırık
	vec2 oh = floor(vec2(u / 12.5, y / 4.6));
	vec2 of_ = abs(fract(vec2(u / 12.5, y / 4.6)) - 0.5) * vec2(12.5, 4.6) + (hs(vec2(floor(u / 0.9), sr)) - 0.5) * 1.1;
	float on = step(0.80, hs(oh + 31.0)) * step(of_.x, 1.6 + 3.2 * hs(oh + 3.0)) * step(of_.y, 0.8 + 1.1 * hs(oh + 12.0));
	float ya = 1.0 - smoothstep(170.0, 300.0, uz);
	vec3 tr = mix(vec3(0.56, 0.485, 0.39), vec3(0.93, 0.82, 0.635), smoothstep(0.30, 0.64, lk));
	tr *= mix(vec3(0.72, 0.73, 0.68), vec3(1.0), smoothstep(-0.5, 6.0, y + (lk - 0.5) * 6.0)) * mix(1.0, 1.05, smoothstep(7.0, 11.0, y));      // dip nemli ve koyu
	tr *= mix(1.0, mix(0.86, 1.13, bl), ya);
	float ta = mix(0.26, 0.48, ya) * dk;                                 // surun kendi dokusundaki eş aralıklı akıntı perdesi örtülür
	vec2 bf = vec2(fract(u / 1.12 + hs(vec2(sr, 3.0)) * 5.0), fract(y / 0.60));
	float ince = (1.0 - smoothstep(0.12, 0.42, fwidth(y) / 0.60)) * dk;      // derz ve taşın üst kenarı: yalnız piksel yetince
	tr *= 1.0 - ince * 0.17 * max(1.0 - smoothstep(0.04, 0.20, bf.y), 1.0 - smoothstep(0.02, 0.10, bf.x));
	tr *= 1.0 + ince * 0.12 * smoothstep(0.72, 0.95, bf.y);
	tr = mix(tr, mix(vec3(0.62, 0.43, 0.32), vec3(0.74, 0.55, 0.42), bl), on * dk); ta = max(ta, on * dk * 0.44);
	// kuşatma yaralarının (sur_yara_mal) çevresindeki is ve taş tozu; bir de yürüme yolundan aşağı basamak basamak inen bir çatlak (iki uzak köşede; bir karede yalnız biri görünür)
	if (yara > 0.0 && n.z > 0.3) {
		vec2 q = vec2(dp.x - merkez.x, y);
		float w_ = (gu(q * 0.55) - 0.5) * 3.0 + (gu(q * 1.7 + 4.0) - 0.5) * 1.0;
		float da = abs(q.x - 35.2) - 1.4 - 0.30 * q.y + w_, db = abs(q.x + 25.6 - q.y * 0.42) - 1.0 - 0.18 * q.y + w_;
		float is_ = (1.0 - smoothstep(0.0, 2.6, min(da, db))) * smoothstep(0.5, 3.0, y);
		tr = mix(tr, vec3(0.50, 0.42, 0.335), is_ * 0.55); ta = max(ta, is_ * 0.42);
		float si = floor(y / 0.60);
		float cx = (q.x > 20.0 ? 76.0 : -38.0) + (12.0 - y) * 0.24 + (hs(vec2(si, 21.0)) - 0.5) * 1.5 + (gu(vec2(y * 0.45, 3.0)) - 0.5) * 2.2;
		float ce = mix(0.10, 0.34, smoothstep(2.5, 12.0, y)) * (0.7 + 0.6 * hs(vec2(si, 5.0)));
		float cp = max(fwidth(q.x), 0.02), ck = (1.0 - smoothstep(ce, ce + cp, abs(q.x - cx))) * smoothstep(2.0, 3.4, y) * min(ce * 2.0 / cp, 1.0);
		tr = mix(tr, vec3(0.20, 0.165, 0.145), ck); ta = max(ta, ck * 0.80);
	}
	float yuz = 1.0 - smoothstep(-0.02, 0.24, dot(n, gunes));      // 1: güneş görmeyen yüz
	float g = 0.0;
	for (int i = 0; i < adet; i++) {
		vec4 k = kule[i];
		if (dp.x > k.x - 0.4 && dp.x < k.y + 0.4 && dp.z > arka[i] + 0.4) { continue; }      // kulenin kendisi
		if (dp.z > k.z || dp.y > k.w) { continue; }
		float a = (k.x - dp.x) / gunes.x, b = (k.y - dp.x) / gunes.x;
		float c = (arka[i] - dp.z) / gunes.z, d = (k.z - dp.z) / gunes.z;
		float t0 = max(max(min(a, b), min(c, d)), 0.0), t1 = min(max(a, b), max(c, d));
		g = max(g, smoothstep(0.0, 0.9, t1 - t0) * (1.0 - smoothstep(k.w - 0.7, k.w + 0.1, dp.y + gunes.y * t0)));
	}
	g = max(g * 0.92, yuz);
	bulut_l = 0.0;
	float bg = leke_pay(dp.xz - merkez) * min(leke_g * 2.0, 1.0);          // surun yarısı bulut gölgesinde, bir kule ışıkta
	float ay = (1.0 - smoothstep(0.0, 4.5, dp.y - dip)) * 0.40;      // dipte biriken gölge
	float al = mix(0.08 + 0.20 * smoothstep(160.0, 280.0, uz), 0.70, g);
	al = max(max(al, bg * 0.52), ay * (1.0 - 0.3 * g)) * step(-0.5, dp.y - dip);
	vec3 r = dog(mix(isik_r.rgb, golge_r.rgb, max(max(g, bg), smoothstep(0.05, 0.35, ay))));
	float pus = 1.0 - exp(-uz * sis.w);
	vec3 ust_ = cik(mix(r, sis.rgb, pus) * is_t0.x), alt_ = cik(mix(dog(tr) * isik_k, sis.rgb, pus) * is_t0.x);
	al *= guc; ta *= guc;
	float top_ = 1.0 - (1.0 - al) * (1.0 - ta);          // iki geçiş tek çizimde: altta taş, üstte gölge
	ALBEDO = (ust_ * al + alt_ * ta * (1.0 - al)) / max(top_, 0.001);
	ALPHA = top_;
}
"""
		var m := ShaderMaterial.new()
		m.shader = s
		m.render_priority = -60          # gökten sonra, dumandan ve bulut gölgesinden önce
		_mal["surgolge"] = m
	return _mal["surgolge"]


## Karşı surdaki iki kuşatma yarası (batarya_yara.py; içi P2'nin yara betiğiyle kuruldu). Sur kesilmez: ağ gerçek yerinde, duvarın İÇİNDE durur,
## köşeleri bakış doğrultusunda öne çekilir (ekrandaki yeri değişmez) ve bakış ışını duvarın yüzünü deliğin çizgisi dışında kesiyorsa çizilmez.
## Güneş de aynı çizgiden süzülür: kenarın kalınlığı içeri gerçek gölge düşürür.
static func sur_yara_mal() -> ShaderMaterial:
	if not _mal.has("suryara"):
		var s := Shader.new()
		s.code = """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/shaders/isik.gdshaderinc"
uniform sampler2D kenar : filter_nearest, repeat_disable;       // x: yükseklik dilimi, y: yara; R sol, G sağ (m)
uniform vec3 yer;                                    // topun x'i, duvarın dibi, duvarın yüzü
uniform vec3 gunes = vec3(0.0, 1.0, 0.0);
uniform vec3 isik_k = vec3(1.0);
uniform vec3 gok_k = vec3(0.3);
uniform vec4 sis = vec4(0.0);
""" + KOD_BULUT + """
varying vec3 dp;
varying vec3 dn;
void vertex() {
	dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float cz = CAMERA_POSITION_WORLD.z, one = 0.45 - min(max(yer.z - dp.z, 0.0) * 0.2, 0.39);      // derinlik: duvarın yüzünün 6-45 cm önü (önündeki patlamayı, dumanı örtmesin)
	float kat = cz > yer.z + 0.6 ? clamp((max(yer.z, dp.z) + one - cz) / min(dp.z - cz, -0.01), 0.05, 1.0) : 1.0;
	POSITION = PROJECTION_MATRIX * vec4(v * kat, 1.0);
}
float hs(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float delik(vec3 p, vec3 y, float k, float yum) {      // p'den y doğrultusunda duvarın yüzüne: çizginin içindeyse 1
	float t = (yer.z - p.z) / y.z;
	vec2 q = p.xy + y.xy * t - yer.xy;
	vec2 e = texture(kenar, vec2(clamp(q.y, 0.0, 15.9) / 16.0, k)).rg;
	return clamp(min(q.x - e.x, e.y - q.x) / yum + 0.5, 0.0, 1.0) * step(0.02, e.y - e.x);
}
void fragment() {
	float k = UV.x < 0.5 ? 0.25 : 0.75, ic = step(0.75, UV.y), cen = step(0.25, UV.y) * (1.0 - ic);
	vec3 bk = CAMERA_POSITION_WORLD - dp;
	if (ic > 0.5 && dp.z < yer.z - 0.03 && dp.y - yer.y < 12.05 && delik(dp, bk, k, 0.02) < 0.5) { discard; }
	vec3 n = normalize(dn);
	float l = max(dot(n, gunes), 0.0), g = 1.0;
	if (ic > 0.5) { g = gunes.z > 0.05 && dp.z < yer.z - 0.03 ? delik(dp, gunes, k, 0.35) : step(0.05, gunes.z); }
	bulut_l = 0.0;
	g *= 1.0 - leke_pay(dp.xz - merkez) * min(leke_g * 2.0, 1.0) * 0.78;
	vec3 r = COLOR.rgb;                                  // köşe rengi zaten doğrusal gelir
	float ay = COLOR.a;
	if (cen > 0.5) {                                     // çentiğin kıyısı taş taş kopuk; ardındaki iç surun sıraları ve tuğla kuşağı
		vec2 q = dp.xy - yer.xy, e = texture(kenar, vec2(0.80, k)).rg;
		float sr = floor(q.y / 0.42);
		if (q.x < e.x + 0.9 * hs(vec2(sr, 3.0)) + 0.35 * (13.4 - q.y) || q.x > e.y - 0.9 * hs(vec2(sr, 8.0)) - 0.35 * (13.4 - q.y)) { discard; }
		if (q.y < 12.0 + 0.55 * hs(vec2(floor(q.x / 0.62), 5.0))) { discard; }
		r *= mix(0.70, 1.02, hs(vec2(floor(q.x / 0.95 + hs(vec2(sr, 1.0)) * 4.0), sr)));
		r *= mix(vec3(1.0), vec3(0.80, 0.60, 0.52), step(12.75, q.y) * step(q.y, 13.05));
	} else if (ic < 0.5) { r *= vec3(0.70, 0.66, 0.60); }
	vec3 c = r * (isik_k * l * g * 2.1 + gok_k * (0.12 + 0.88 * ay) * (0.75 + 0.25 * n.y));
	c = mix(c, r * 1.25 * (isik_k * max(gunes.z, 0.0) * g * 2.0 + gok_k), cen);          // çentiğin ardındaki iç sur
	float uz = length(bk);
	ALBEDO = cik(mix(c, sis.rgb, 1.0 - exp(-uz * sis.w)) * is_t0.x);
}
"""
		var m := ShaderMaterial.new()
		m.shader = s
		var Y: GDScript = load("res://scripts/world/ist/batarya_yara.gd")
		var im := Image.create(Y.SATIR, 2, false, Image.FORMAT_RGF)
		for k in 2:
			for i: int in Y.SATIR:
				im.set_pixel(i, k, Color(Y.KENAR[k][0][i], Y.KENAR[k][1][i], 0.0))
		m.set_shader_parameter("kenar", ImageTexture.create_from_image(im))
		_mal["suryara"] = m
	return _mal["suryara"]


## Ovanın yüzüne ikinci geçiş: bulut gölgesi (ovanın ortak gölgelendiricisi değişmez)
static func ova_leke_mal() -> ShaderMaterial:
	if not _mal.has("ovaleke"):
		var s := Shader.new()
		s.code = """shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://scripts/shaders/isik.gdshaderinc"
""" + KOD_BULUT + """
varying vec3 dp;
void vertex() { dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	bulut_l = 0.0;
	float g = is_t0.y < 1.001 ? leke_pay(dp.xz - merkez) * leke_g : 0.0;
	float uz = distance(dp, CAMERA_POSITION_WORLD);
	ALBEDO = cik(mix(vec3(0.020, 0.022, 0.030), is_sis.rgb, is_sispay(uz)) * is_t0.x);
	ALPHA = g * 0.50;
}
"""
		var m := ShaderMaterial.new()
		m.shader = s
		m.render_priority = -3          # mevzinin ova örtüsünden (−2) önce
		_mal["ovaleke"] = m
	return _mal["ovaleke"]


## Gece surun üstüne ikinci geçiş: kule ve sur yolu ateşleri taşı gerçekten aydınlatır (nokta ışık 130 m öteye konmaz, bütçe ister)
static func sur_ates_mal() -> ShaderMaterial:
	if not _mal.has("surates"):
		var s := Shader.new()
		s.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 ates[24];            // yer (dünya), menzil
uniform int adet = 0;
varying vec3 dp;
varying vec3 dn;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	vec3 n = normalize(dn);
	float t = 0.0;
	for (int i = 0; i < adet; i++) {
		vec3 v = ates[i].xyz - dp;
		float u = length(v), r = ates[i].w;
		if (u > r) { continue; }
		float q = 1.0 - u / r, f = float(i);
		t += q * q * (0.30 + 0.70 * max(dot(n, v / max(u, 0.01)), 0.0)) * (0.90 + 0.07 * sin(TIME * 7.3 + f * 2.1) + 0.04 * sin(TIME * 17.0 + f * 5.0));
	}
	if (t < 0.004) { discard; }
	float sira = floor(dp.y / 0.62), tas = h21(vec2(floor((dp.x + dp.z) / 1.25 + 0.5 * mod(sira, 2.0)), sira));      // taş taş ton: düz turuncu leke okunmasın
	ALBEDO = vec3(1.0, 0.46, 0.17) * min(t, 1.1) * 0.62 * (0.72 + 0.40 * tas);
}
"""
		var m := ShaderMaterial.new()
		m.shader = s
		m.render_priority = -60
		_mal["surates"] = m
	return _mal["surates"]


static func _yergolge_mal() -> ShaderMaterial:
	if not _mal.has("yergolge"):
		var s := Shader.new()
		s.code = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://scripts/shaders/isik.gdshaderinc"
uniform vec3 yon = vec3(1.0, 0.0, 0.0);      // gölgenin yerdeki yönü × 1 m boyun gölgesi
uniform float guc = 0.0;
varying float uz;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float b = length(MODEL_MATRIX[1].xyz);
	float L = min(length(yon.xz), 3.0) * 1.75 * b;
	vec2 y = normalize(yon.xz + vec2(0.0001, 0.0));
	vec2 q = o.xz + y * (VERTEX.y + 0.5) * (L + 0.5 * b) - y * 0.25 * b + vec2(-y.y, y.x) * VERTEX.x * 0.85 * b;
	vec3 w = vec3(q.x, o.y + 0.07, q.y);
	uz = distance(w, CAMERA_POSITION_WORLD);
	w += normalize(CAMERA_POSITION_WORLD - w) * min(uz * 0.006, 0.6);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(w, 1.0));
}
void fragment() {
	vec2 q = abs(UV - 0.5) * 2.0;
	float en = mix(0.62, 1.0, smoothstep(0.0, 0.35, 1.0 - abs(UV.y - 0.45) * 1.7));
	ALBEDO = cik(mix(is_ust.rgb * 0.06, is_sis.rgb, is_sispay(uz)) * is_t0.x);
	ALPHA = guc * (1.0 - smoothstep(0.35, 1.0, q.x / en)) * (1.0 - smoothstep(0.72, 1.0, q.y)) * smoothstep(38.0, 60.0, uz);
}
"""
		var m := ShaderMaterial.new()
		m.shader = s
		m.render_priority = 1
		_mal["yergolge"] = m
	return _mal["yergolge"]


## Donmuş kalabalığın (hücum sırası, topçular, nöbetçiler) kenar ışığı gece her kıvrımı pembe çizgiyle dolduruyordu: aynı doku, mevzinin
## ışığıyla. `kok`: bölümün kökü; yalnız malzeme değişir, dönüşümlere dokunulmaz.
static func kalabalik_giydir(kok: Node) -> void:
	if OS.has_environment("GDERI_ISIK0"):
		return
	for n in kok.find_children("*", "MultiMeshInstance3D", true, false):
		var mi := n as MultiMeshInstance3D
		if mi.multimesh == null or mi.multimesh.mesh == null or not mi.multimesh.mesh.has_meta("gderi") or not (mi.material_override is BaseMaterial3D):
			continue
		var dok := (mi.material_override as BaseMaterial3D).albedo_texture
		if dok != null and not mi.multimesh.use_custom_data and not mi.multimesh.use_colors:
			mi.material_override = _bolluk_mal(dok, false)


## Manivela duruşundaki kişinin elindeki sırık balyoz olur: başı yerde, iki el sapında (Urban)
static func balyoz(alet: Node3D) -> void:
	if alet == null or ag("bat_alet", "Balyoz") == null:
		return
	for n in alet.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).visible = false
	_ekle(alet, ag("bat_alet", "Balyoz"), malzeme("bat_alet"), "Balyoz")


## Balyoz tek elde, gövdenin yanında dik: başı yerde (Person.equip "spear" duruşu: sap omzun önünde ve dışında, dibi yerde)
static func balyoz_yan(kisi: Person) -> void:
	kisi.equip("spear")
	var sp := kisi.find_child("Spear", true, false) as Node3D
	if sp == null or ag("bat_alet", "Balyoz") == null:
		return
	for n in sp.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).visible = false
	var b := _ekle(sp, ag("bat_alet", "Balyoz"), malzeme("bat_alet"), "Balyoz")
	b.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.655, 0))      # sapın dibi mızrağınkiyle aynı yerde (−0,40)


## Elde taşınan kovanın suyu camgöbeği parlıyordu: aynı doku, su koyu ve durgun
static func kova_koyu(alet: Node3D) -> void:
	if alet == null or OS.has_environment("GDERI_ISIK0"):
		return
	for n in [alet] + alet.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or not (mi.get_active_material(0) is BaseMaterial3D):
			continue
		var dok := (mi.get_active_material(0) as BaseMaterial3D).albedo_texture
		if dok == null:
			continue
		var m: ShaderMaterial = ISIK.malzeme(dok, null, null)
		var s := Shader.new()
		s.code = ISIK.KOD_ORTAK.replace("vec3 o = texture(orm, UV).rgb;", "vec3 o = vec3(1.0, 0.85, 0.0);").replace("vec3 nm = texture(kabart, UV).rgb;", "vec3 nm = vec3(0.5, 0.5, 1.0);") \
			.replace("vec3 a = dog(a0);", "float su = smoothstep(0.01, 0.07, a0.b - a0.r) * smoothstep(0.25, 0.40, a0.b);\n	a0 = mix(a0, vec3(0.10, 0.12, 0.115) + a0 * 0.08, su);\n	o.g = mix(o.g, 0.18, su);\n	vec3 a = dog(a0);")
		m.shader = s
		mi.material_override = m


static func _bolluk_mal(dok: Texture2D, boyali := true) -> ShaderMaterial:
	var ad := "bolluk%d%s" % [dok.get_instance_id(), boyali]
	if not _mal.has(ad):
		var m: ShaderMaterial = ISIK.malzeme(dok, null, null)
		var s := Shader.new()
		var k: String = ISIK.KOD_ORTAK.replace("cull_back", "cull_disabled").replace("void fragment() {", "varying vec4 kaftan;\nvarying vec3 kv;\nvarying float kuz;\nvoid vertex() { kaftan = INSTANCE_CUSTOM; kv = VERTEX; kuz = distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD); }\nvoid fragment() {")
		k = k.replace("vec3 o = texture(orm, UV).rgb;", "vec3 o = vec3(1.0, 0.92, 0.0);").replace("vec3 nm = texture(kabart, UV).rgb;", "vec3 nm = vec3(0.5, 0.5, 1.0);")
		k = k.replace("texture(renk, UV).rgb * ton * mix(vec3(1.0), COLOR.rgb, kose);", """texture(renk, UV).rgb * COLOR.rgb;
	float kz = smoothstep(0.46, 0.66, (a0.r - max(a0.g, a0.b)) / max(a0.r, 0.04));
	a0 = mix(a0, kaftan.rgb * clamp(a0.r / 0.62, 0.35, 1.25), kz);
	// uzakta doku benek benek eziliyordu: başlık, yüz, kaftan, kuşak, çizme tek tek okunan sade bloklar (sırık ve mızrak kendi dokusunda)
	float bh = kv.y + kaftan.a * 0.05;
	vec3 kf = mix(vec3(dot(kaftan.rgb, vec3(0.35, 0.50, 0.15))), kaftan.rgb, kaftan.b > kaftan.r ? 0.42 : 0.80) * 0.92;
	vec3 sd = mix(vec3(0.24, 0.17, 0.13), kf, smoothstep(0.24, 0.30, bh));
	sd = mix(sd, kf.brg * 0.30 + vec3(0.14, 0.12, 0.10), (1.0 - smoothstep(0.52, 0.60, bh)) * smoothstep(0.24, 0.30, bh) * step(0.5, fract(kaftan.a * 3.7)));
	sd = mix(sd, fract(kaftan.a * 7.3) > 0.5 ? vec3(0.78, 0.60, 0.27) : vec3(0.80, 0.75, 0.64), smoothstep(0.93, 0.95, bh) * (1.0 - smoothstep(1.03, 1.05, bh)));
	sd = mix(sd, vec3(0.66, 0.47, 0.35), smoothstep(1.44, 1.48, bh));
	sd = mix(sd, vec3(0.88, 0.84, 0.75), smoothstep(1.60, 1.64, bh));
	a0 = mix(a0, sd, 0.82 * smoothstep(20.0, 36.0, kuz) * (1.0 - smoothstep(0.34, 0.42, length(kv.xz))));
	a0 = is_t0.y > 1.001 ? mix(vec3(dot(a0, vec3(0.35, 0.50, 0.15))), a0, 0.62) * 0.70 : a0;      // gece meşalesiz kırmızı kendiliğinden yanar gibiydi
	a0 = mix(a0, 1.0 - (1.0 - a0) * (1.0 - a0 * 0.45), step(is_t0.y, 1.001));      // gündüz: güneşi arkadan alan saf tek koyu lekeydi""" if boyali else "texture(renk, UV).rgb * COLOR.rgb;")
		k = bulut_kod(k)
		s.code = k
		m.shader = s
		_mal[ad] = m
	return _mal[ad]


## Kırlangıç kuyruklu sancaklar (ilk plandakiler gibi: kenarı sırma, ortası hilal), rüzgârda dalgalı; hepsi tek çoklu çizim.
## `liste`: [[göndere bağlı üst köşe, renk, dönüş (rad)], …]
static func sancaklar(ebeveyn: Node3D, liste: Array) -> bool:
	if not var_mi() or OS.has_environment("GDERI_ISIK0"):
		return false
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _sancak_ag()
	mm.instance_count = liste.size()
	for i in liste.size():
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(liste[i][2])), liste[i][0]))
		mm.set_instance_custom_data(i, liste[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Sancaklar"
	mi.multimesh = mm
	mi.material_override = _sancak_mal()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ebeveyn.add_child(mi)
	return true


static func _sancak_ag() -> Mesh:
	if not _ag.has("sancak"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var nx := 9
		var ny := 6
		for j in ny + 1:
			for i in nx + 1:
				var u := float(i) / nx
				var v := float(j) / ny
				var uc := 1.0 - 0.36 * absf(fposmod(v * 2.0 + 0.5, 1.0) - 0.5) * 2.0 if j % 1 == 0 else 1.0
				st.set_uv(Vector2(u * uc, v))
				st.set_normal(Vector3.BACK)
				st.set_tangent(Plane(1, 0, 0, 1))
				st.add_vertex(Vector3(2.2 * u * uc, -1.4 * v - 0.10 * u, 0))
		for j in ny:
			for i in nx:
				var a := j * (nx + 1) + i
				for q: int in [a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1]:
					st.add_index(q)
		_ag["sancak"] = {"m": st.commit()}
	return _ag["sancak"]["m"]


static func _sancak_mal() -> ShaderMaterial:
	if not _mal.has("sancak"):
		var m: ShaderMaterial = ISIK.malzeme(null, null, null)
		var s := Shader.new()
		var k: String = ISIK.KOD_ORTAK.replace("cull_back", "cull_disabled").replace("void fragment() {", """uniform float bez_gece = 1.0;
varying vec3 bez;
varying float kiv;
void vertex() {
	bez = INSTANCE_CUSTOM.rgb * bez_gece;
	float f = MODEL_MATRIX[3].x * 1.7 + TIME * 2.1;
	float w = sin(UV.x * 5.2 - f + UV.y * 1.1);
	kiv = cos(UV.x * 5.2 - f + UV.y * 1.1) * UV.x;
	VERTEX.z += w * 0.16 * UV.x;
	VERTEX.y -= 0.12 * UV.x * UV.x;
	NORMAL = normalize(vec3(-kiv * 0.38, 0.0, 1.0));
}
void fragment() {""")
		k = k.replace("vec3 o = texture(orm, UV).rgb;", "vec3 o = vec3(1.0, 0.86, 0.0);").replace("vec3 nm = texture(kabart, UV).rgb;", "vec3 nm = vec3(0.5, 0.5, 1.0);")
		k = k.replace("texture(renk, UV).rgb * ton * mix(vec3(1.0), COLOR.rgb, kose);", """bez * (0.90 + 0.14 * kiv);
	vec2 q = UV * vec2(2.2, 1.4);
	float uc = 1.0 - 0.36 * abs(fract(UV.y * 2.0 + 0.5) - 0.5) * 2.0;
	float kenar = min(min(q.y, 1.4 - q.y), min(q.x, (uc - UV.x) * 2.2 * 0.72));
	vec3 sirma = dot(bez, vec3(0.33)) > 0.6 ? vec3(0.62, 0.17, 0.15) : vec3(0.80, 0.62, 0.28);
	float ay = step(length(q - vec2(0.72, 0.70)), 0.30) * step(0.245, length(q - vec2(0.82, 0.70)));
	a0 = mix(a0, sirma, max(step(0.055, kenar) * step(kenar, 0.105), ay));""")
		s.code = k
		m.shader = s
		_mal["sancak"] = m
	return _mal["sancak"]


# ---------------------------------------------------------------- namlu ve kızak kancası, komşu bataryalar, tahta

## Dökümhanenin dev namlusu ve kızağı (assets/models/g/top/dev_namlu, dev_kizak) İKİSİ de geldiyse giydirilir; gelmediyse eski
## ilkel top görünür. Kızağın sıfırı topun kökü (yer), namlununki Pivot'tur (0; 1,6; 0). Düğüm adları ve çarpışma değişmez.
## UZAK'tan ötede dökümhanenin uzak kademesi (dev_top_k1, aynı atlaslar) çizilir.
static func top_giydir(kizak: Node3D, pivot: Node3D) -> bool:
	if not (TAS.var_mi("dev_namlu") and TAS.var_mi("dev_kizak")):
		return false
	var k1 := ResourceLoader.exists(TAS.YOL + "dev_top_k1.glb")
	for q: Array in [[kizak, "dev_kizak"], [pivot, "dev_namlu"]]:
		for n in (q[0] as Node3D).find_children("*", "MeshInstance3D", true, false):
			(n as MeshInstance3D).visible = false
		var s: Node3D = (load(TAS.YOL + q[1] + ".glb") as PackedScene).instantiate()
		for n in s.get_children():
			if String(n.name).begins_with("dev_gulle"):       # yedek gülleler mevzinin yatağında kullanılır (GULLE)
				s.remove_child(n)
				n.free()
		for n in ([s] + s.find_children("*", "MeshInstance3D", true, false)):
			if n is MeshInstance3D:
				(n as MeshInstance3D).material_override = malzeme(q[1])
				(n as MeshInstance3D).lod_bias = 24.0      # otomatik ayrıntı düşürme yakında bile namlu dudağını köşeli kırıyordu; uzakta _k1 var
		(q[0] as Node3D).add_child(s)
		_top_ek(q[0], q[1], k1)
		if k1:
			for n in ([s] + s.find_children("*", "MeshInstance3D", true, false)):
				if n is MeshInstance3D:
					(n as MeshInstance3D).visibility_range_end = UZAK
					(n as MeshInstance3D).visibility_range_end_margin = 4.0
			var u := TAS.ag("dev_top_k1", q[1] + "_k1")
			var mi := _ekle(q[0], u, malzeme(q[1]), q[1] + "_k1")
			mi.visibility_range_begin = UZAK
			mi.visibility_range_begin_margin = 4.0
	return true


## Topun üstüne oturan ince iş (batarya5.py): tornalanmış yuvarlak dudak, isli namlu içi, dövme kare başlı çiviler. Dökümhanenin ağı aynı kalır
static func _top_ek(kok: Node3D, kume: String, yakin: bool) -> void:
	var l: Array = [["Dudak", malzeme("dev_namlu")], ["Namluici", _koseli("namluici", "COLOR.rgb", 0.82, false)]] if kume == "dev_namlu" else [["Civi", malzeme("dev_kizak")]]
	for q: Array in l:
		var m := ag("bat_topek", q[0])
		if m == null:
			continue
		var mi := _ekle(kok, m, q[1], q[0], q[0] == "Dudak")
		mi.lod_bias = 24.0
		if yakin:
			mi.visibility_range_end = UZAK
			mi.visibility_range_end_margin = 4.0


## Komşu batarya (siege_field._batteries): iri topta B, küçükte A ve C dönüşümlü
static func komsu(ebeveyn: Node3D, xf: Transform3D, iri: bool, sira: int) -> MeshInstance3D:
	var mi := _ekle(ebeveyn, ag("bat_uzak", "KomsuB" if iri else ("KomsuA" if sira % 2 == 0 else "KomsuC")), malzeme("bat_uzak"), "Komsu%d" % sira)
	mi.transform = xf
	return mi


## Komşu bataryanın ateşi (siege_field._fire): namluda kısa parlama, ağızdan ileri fışkırıp yere yayılan ve dağılan yumuşak barut dumanı,
## birkaç ince kıvılcım. Eskiden köşeli küreler, iri kutu parçalar ve dikdörtgen kıvılcımlardı.
static func ates(ebeveyn: Node3D, agiz: Vector3, yon: Vector3, iri: bool, gece: bool) -> bool:
	if not var_mi() or not ResourceLoader.exists(YOL + "bat_duman.webp"):
		return false
	var o := 1.0 if iri else 0.72
	var ton := Color(0.20, 0.20, 0.26) if gece else Color(0.93, 0.90, 0.84)
	# duman: ileri bulut + yerde sürünen perde
	for q: Array in [[22, 5.0, 11.0, 16.0, 1.5, 6.5, 0.25], [14, 1.2, 3.4, 70.0, 2.2, 8.5, 0.12]]:
		var p := _zerre(ebeveyn, agiz + yon * 0.6, int(q[0]), _duman_mal(), float(q[4]) * 2.0 * o, float(q[5]))
		p.direction = yon + Vector3(0, 0.08, 0)
		p.spread = q[3]
		p.initial_velocity_min = float(q[1]) * o
		p.initial_velocity_max = float(q[2]) * o
		p.damping_min = 2.4
		p.damping_max = 4.2
		p.gravity = Vector3(0.12, q[6], 0)
		p.anim_offset_max = 0.99
		p.angle_min = -180.0
		p.angle_max = 180.0
		p.angular_velocity_min = -6.0
		p.angular_velocity_max = 6.0
		p.scale_amount_min = 0.7
		p.scale_amount_max = 1.25
		var c := Curve.new()
		c.max_value = 3.2
		c.add_point(Vector2(0, 0.45))
		c.add_point(Vector2(0.18, 1.35))
		c.add_point(Vector2(1, 3.0))
		p.scale_amount_curve = c
		p.color_ramp = _rampa([[0.0, Color(1.0, 0.72, 0.38, 0.0)], [0.02, Color(1.0, 0.72, 0.38, 0.9)], [0.09, Color(ton.r, ton.g, ton.b, 0.85)], [0.45, Color(ton.r, ton.g, ton.b, 0.5)], [1.0, Color(ton.r, ton.g, ton.b, 0.0)]])
	# namlu parlaması ve kıvılcım: yumuşak nokta, ekleyerek
	var f := _zerre(ebeveyn, agiz + yon * 0.5, 5, _parlak_mal(), 2.6 * o, 0.16)
	f.direction = yon
	f.spread = 10.0
	f.initial_velocity_min = 4.0
	f.initial_velocity_max = 14.0
	f.color_ramp = _rampa([[0.0, Color(1.0, 0.88, 0.6, 1.0)], [1.0, Color(1.0, 0.4, 0.1, 0.0)]])
	var k := _zerre(ebeveyn, agiz + yon * 0.8, 18, _parlak_mal(), 0.10, 0.9)
	k.direction = yon + Vector3(0, 0.15, 0)
	k.spread = 22.0
	k.initial_velocity_min = 8.0
	k.initial_velocity_max = 20.0
	k.damping_min = 3.0
	k.damping_max = 7.0
	k.gravity = Vector3(0, -7.0, 0)
	k.color_ramp = _rampa([[0.0, Color(1.0, 0.86, 0.55, 1.0)], [0.6, Color(1.0, 0.5, 0.15, 0.9)], [1.0, Color(0.8, 0.2, 0.05, 0.0)]])
	return true


static func _zerre(ebeveyn: Node3D, yer: Vector3, sayi: int, mal: Material, boy: float, omur: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * boy
	q.material = mal
	p.mesh = q
	p.amount = sayi
	p.lifetime = omur
	p.one_shot = true
	p.explosiveness = 0.92
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ebeveyn.add_child(p)
	p.global_position = yer
	p.emitting = true
	p.get_tree().create_timer(omur + 0.5).timeout.connect(p.queue_free)
	return p


static func _rampa(l: Array) -> Gradient:
	var r := Gradient.new()
	r.set_offset(0, l[0][0])
	r.set_color(0, l[0][1])
	r.set_offset(1, l[-1][0])
	r.set_color(1, l[-1][1])
	for i in range(1, l.size() - 1):
		r.add_point(l[i][0], l[i][1])
	return r


static func _duman_mal() -> StandardMaterial3D:
	if not _mal.has("ates_duman"):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(YOL + "bat_duman.webp")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.particles_anim_h_frames = 2
		m.particles_anim_v_frames = 2
		m.particles_anim_loop = false
		_mal["ates_duman"] = m
	return _mal["ates_duman"]


static func _parlak_mal() -> StandardMaterial3D:
	if not _mal.has("ates_parlak"):
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(1.0, 0.5)
		g.gradient = _rampa([[0.0, Color(1, 1, 1, 1)], [0.35, Color(1, 1, 1, 0.55)], [1.0, Color(1, 1, 1, 0)]])
		var m := StandardMaterial3D.new()
		m.albedo_texture = g
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_mal["ates_parlak"] = m
	return _mal["ates_parlak"]


## Hücum ovasındaki topların toprak tabyası (assault._earthwork'un düz kutuları yerine): yay biçiminde yığın, uçları söner, üstünde
## altı örme sepet; ortası (namlunun önü) alçak. Yerel -z sura bakar.
static func tabya(ebeveyn: Node3D, tohum := 0) -> bool:
	if not var_mi():
		return false
	var g := FastNoiseLite.new()
	g.seed = 1453 + tohum
	g.frequency = 0.35
	var c := Curve3D.new()
	for q: Array in [[Vector3(-8.4, 0, -1.6), Vector3(0.4, 0, -2.2)], [Vector3(-6.0, 0, -7.1), Vector3(1.7, 0, -1.0)], [Vector3(0, 0, -8.4), Vector3(2.6, 0, 0)],
			[Vector3(6.0, 0, -7.1), Vector3(1.7, 0, 1.0)], [Vector3(8.4, 0, -1.6), Vector3(0.4, 0, 2.2)]]:
		c.add_point(q[0], -q[1], q[1])
	var boy := c.get_baked_length()
	var kes := [-1.9, -1.35, -0.8, -0.25, 0.3, 0.9, 1.5, 2.1]
	var yuk := [-0.08, 0.5, 1.15, 1.62, 1.6, 1.1, 0.45, -0.08]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var N := 30
	for i in N + 1:
		var s := boy * i / N
		var p := c.sample_baked(s)
		var d := (c.sample_baked(minf(s + 0.1, boy)) - c.sample_baked(maxf(s - 0.1, 0.0))).normalized()
		var y := Vector3(d.z, 0, -d.x)                         # sura bakan yan
		var uc := smoothstep(0.0, 2.6, minf(s, boy - s))
		var orta := 1.0 - 0.42 * (1.0 - smoothstep(0.7, 2.0, absf(p.x)))       # mazgal: namlunun önü alçak
		for k in kes.size():
			var v := p + y * float(-kes[k]) * (0.6 + 0.4 * uc) + Vector3(g.get_noise_2d(s, k * 3.0), 0, g.get_noise_2d(s + 40.0, k * 3.0)) * 0.35
			v.y = float(yuk[k]) * uc * orta * (1.0 + g.get_noise_2d(s * 0.6, 90.0) * 0.3) + g.get_noise_2d(v.x * 2.0, v.z * 2.0) * 0.16 * uc if yuk[k] > 0.0 else -0.08
			st.add_vertex(v)
	var n := kes.size()
	for i in N:
		for k in n - 1:
			var a := i * n + k
			for q: int in [a, a + 1, a + n, a + 1, a + n + 1, a + n]:
				st.add_index(q)
	st.generate_normals()
	var ag_ := st.commit()
	var yon: PackedVector3Array = ag_.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
	if yon[(N / 2) * n + 3].y < 0.0:
		ag_ = _ters(ag_)
	_ekle(ebeveyn, ag_, yer_malzeme(false, true), "Tabya")
	var l: Array = []
	for i in 6:
		var x: float = [-5.0, -3.75, -2.5, 2.5, 3.75, 5.0][i]
		var z := -8.25 + absf(x) * absf(x) * 0.045
		l.append([["SepetOrta", "SepetOrta2"][i % 2], Transform3D(Basis.from_euler(Vector3(g.get_noise_1d(i * 9.0) * 0.12, i * 1.7, g.get_noise_1d(i * 9.0 + 50.0) * 0.12)) * Basis.from_scale(Vector3(0.9, 0.72, 0.9)), Vector3(x, 1.12, z))])
	_ekle(ebeveyn, _birlestir("bat_sepet", l), malzeme("bat_sepet"), "TabyaSepet")
	return true


## Ovadaki gülle çukuru (siege_field._no_mans_land): düzensiz kenarlı, kabarık toprak halkası ve koyu dibi olan tek ağ, birim yarıçap.
## Renk köşede; dış kenar yerin altına iner, ova ile sert çizgi yapmaz.
static func cukur_ag() -> ArrayMesh:
	if _ag.has("cukur"):
		return _ag["cukur"]
	var g := FastNoiseLite.new()
	g.seed = 29
	g.frequency = 0.9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 20
	# [yarıçap, yükseklik, renk]
	var h := [[0.0, 0.015, Color(0.36, 0.34, 0.32)], [0.38, 0.03, Color(0.42, 0.40, 0.37)], [0.66, 0.11, Color(0.62, 0.59, 0.55)], [0.84, 0.21, Color(0.92, 0.89, 0.84)], [1.02, 0.12, Color(0.88, 0.86, 0.80)], [1.34, -0.05, Color(0.80, 0.80, 0.72)]]
	for i in h.size():
		for k in N + 1:
			var a := TAU * (k % N) / N
			var d := Vector2(cos(a), sin(a))
			var n := g.get_noise_3d(d.x * 1.4, d.y * 1.4, i * 0.35)
			var n2 := g.get_noise_3d(d.x * 4.0, d.y * 4.0, 7.0 + i)
			var r: float = h[i][0] * (1.0 + 0.34 * n + 0.16 * n2)
			var y: float = h[i][1] + (0.10 * n2 + 0.05 * n) * (1.0 if i in [2, 3, 4] else 0.0)
			st.set_smooth_group(0)
			st.set_color((h[i][2] as Color).darkened(clampf(0.12 - n2 * 0.35, 0.0, 0.3)))
			st.set_uv(d * r)
			st.set_tangent(Plane(1, 0, 0, 1))
			st.add_vertex(Vector3(d.x * r, y, d.y * r))
	for i in h.size() - 1:
		for k in N:
			var a := i * (N + 1) + k
			var b := a + N + 1
			for t: int in ([a, b, b + 1, a, b + 1, a + 1] if i > 0 else [a, b, b + 1]):
				st.add_index(t)
	st.generate_normals()
	_ag["cukur"] = st.commit()
	return _ag["cukur"]


## Oyuncunun tokmak sehpası: cannon_crew'un ince direklerini gizler; tokmak mevzinin alçak sehpasında (SehpaYatik) YATAY durur: dik
## duran 2,7 m'lik sırık ateş edilen yerde topu ikiye bölüyordu. Alma yeri, alma ve bırakma cannon_crew'da aynen.
static func sehpa_tak(ekip: Node) -> void:
	var t: Node3D = ekip.get("_rammer_prop")
	if not var_mi() or t == null or t.get_index() == 0:
		return
	var st := t.get_parent().get_child(t.get_index() - 1) as Node3D
	if st == null or st.get_child_count() != 3 or Vector2(st.global_position.x - t.global_position.x, st.global_position.z - t.global_position.z).length() > 0.05:
		return
	st.visible = false
	var y := Yatir.new()
	y.tokmak = t
	var g := ekip.get("recoil_node") as Node3D
	y.kok = g.get_node_or_null("Batarya") if g != null else null
	t.add_child(y)


## Dinlenen tokmağı sehpaya yatırır: cannon_crew onu her bırakışta 15° yatık, dik koyar
class Yatir extends Node:
	const DIK := 0.2617994              # cannon_crew'un duruşu (15°)
	const SEHPA := Vector3(2.45, 0.66, 3.9)      # SehpaYatik'in yeri (batarya_yer.py) ve çatalın yüksekliği: kızağın yanında, namluya koşut.
	# Alma halkası eski yerinde (2,8; 5,6): tokmağın dip ucu halkanın yanında, oyuncunun yolu değişmez
	var tokmak: Node3D
	var kok: Node3D

	func _process(_d: float) -> void:
		if tokmak.visible and absf(tokmak.rotation.x - DIK) < 0.001 and absf(tokmak.rotation.y) < 0.001:
			if kok != null:
				tokmak.global_position = kok.global_transform * SEHPA
			else:
				tokmak.position.y += SEHPA.y - 1.4
			tokmak.basis = Basis(Vector3.RIGHT, -PI * 0.5)


static func tahta(ebeveyn: Node3D) -> bool:
	if not var_mi():
		return false
	_ekle(ebeveyn, ag("bat_depo", "Tahta"), malzeme("bat_depo"), "Tahta")
	return true


## Tahtanın yazısı fırçayla yazılmış harflerle: metin, yer ve en aynı; yalnız yazı tipi ve kireç beyazı
static func tahta_yazi(l: Label3D, en: float) -> void:
	if not var_mi() or not ResourceLoader.exists(YAZI):
		return
	var f: Font = load(YAZI)
	l.font = f
	l.font_size = 96
	l.modulate = Color(0.95, 0.92, 0.83)
	var w := f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
	l.pixel_size = minf(en / maxf(w, 1.0), 0.0024)
	# Harfler tek tek yazılmış gibi: her biri biraz eğik, biraz kaymış, tebeşir damarda kopmuş. Hepsi tek ağ (tek çizim)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cz := SurfaceTool.new()                       # elle çizgiler: harf ağı dizinli, dizinsiz köşe ona eklenince çizilmez
	cz.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 1453
	var ek := func(p: Vector2, q: Vector2, kal: float, eski: float) -> void:
		var d := (q - p).normalized().orthogonal() * kal
		for v: Vector2 in [p + d, q - d, q + d, p + d, p - d, q - d]:
			cz.set_normal(Vector3.BACK)
			cz.set_uv(Vector2(eski, eski))
			cz.add_vertex(Vector3(v.x, v.y, 0.0))
	var x := -w * 0.5
	for c0 in l.text:
		var c := String({"Ü": "U", "Ş": "S", "Ö": "O", "Ç": "C", "Ğ": "G", "İ": "I"}.get(c0, c0))      # bileşik harfin ağı kurulamıyor: işareti elle
		var cw := f.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x
		var o := Vector2(x + cw * 0.5, absf(x) * -0.012)
		if c == "·":
			ek.call(o + Vector2(-5, 0), o + Vector2(5, 1), 5.0, 0.0)
		elif c != " ":
			var tm := TextMesh.new()
			tm.text = c
			tm.font = f
			tm.font_size = 96
			tm.pixel_size = 1.0
			tm.depth = 0.0
			var b := Basis(Vector3.BACK, deg_to_rad(r.randf_range(-9.0, 8.0))) * Basis.from_scale(Vector3(r.randf_range(0.88, 1.08), r.randf_range(0.82, 1.14), 1.0))
			st.append_from(tm, 0, Transform3D(b, Vector3(x + cw * 0.5 + r.randf_range(-2.5, 2.5), r.randf_range(-7.0, 7.0) + absf(x) * -0.012, 0.0)))
			if c0 in ["Ü", "Ö"]:
				ek.call(o + Vector2(-15, 40), o + Vector2(-13, 51), 4.5, 0.0)
				ek.call(o + Vector2(9, 42), o + Vector2(12, 52), 4.5, 0.0)
			elif c0 in ["Ş", "Ç"]:
				ek.call(o + Vector2(1, -34), o + Vector2(4, -43), 3.6, 0.0)
				ek.call(o + Vector2(5, -42), o + Vector2(-6, -51), 3.6, 0.0)
		x += cw
	# alt tahtada silinmiş eski çetele (dünün, evvelki günün atışları)
	for g: Array in [[-0.46, 5], [-0.06, 2], [0.22, 4]]:
		for i in mini(g[1], 4):
			var a := Vector2(g[0] + i * 0.062 + r.randf_range(-0.008, 0.008), -0.522 + r.randf_range(-0.010, 0.010))
			ek.call((a + Vector2(r.randf_range(-0.012, 0.012), -0.062)) / l.pixel_size, (a + Vector2(r.randf_range(-0.012, 0.012), 0.062)) / l.pixel_size, 0.0062 / l.pixel_size, 9.0)
		if g[1] == 5:
			ek.call(Vector2(g[0] - 0.035, -0.554) / l.pixel_size, Vector2(g[0] + 0.225, -0.484) / l.pixel_size, 0.0062 / l.pixel_size, 9.0)
	cz.index()
	st.append_from(cz.commit(), 0, Transform3D.IDENTITY)
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled, depth_draw_never;
varying vec3 tbp;
varying float tbs;
float tbh(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float tbg(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(tbh(i), tbh(i + vec2(1, 0)), f.x), mix(tbh(i + vec2(0, 1)), tbh(i + vec2(1)), f.x), f.y); }
void vertex() { tbp = VERTEX; tbs = step(8.0, UV.x); }
void fragment() {
	float n = tbg(tbp.xy * vec2(0.055, 0.75)) * 0.55 + tbg(tbp.xy * 0.42) * 0.45;      // damar boyunca kopan tebeşir
	float t = tbg(tbp.xy * 0.035 + 7.0);
	ALBEDO = vec3(0.70, 0.67, 0.58);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = smoothstep(0.24, 0.52, n + (t - 0.5) * 0.35) * mix(0.92, 0.40, tbs);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	var mi := MeshInstance3D.new()
	mi.name = "Tebesir"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.scale = Vector3.ONE * l.pixel_size
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.get_parent().add_child(mi)
	mi.transform = l.transform * Transform3D(Basis.from_scale(Vector3.ONE * l.pixel_size), Vector3.ZERO)
	l.visible = false


## Bölük ızgarası cetvelle çizilmiş gibiydi: sıra bozulmadan her er kendi yerinde kımıldamış durur, duruşu ve boyu ayrı.
## Kendi rastgelesi var: çağıranın dizisini (öbür yerleşimleri) oynatmaz. `men`: [Transform3D, renk] listesi
static func boluk_dagit(men: Array, yuk: Callable) -> void:
	if not var_mi():
		return
	var r := RandomNumberGenerator.new()
	r.seed = 5312
	for i in men.size():
		var t: Transform3D = men[i][0]
		var sira := sin(float(i / 5) * 1.9) * 0.28                       # kolun kendi eğriliği
		t.origin += t.basis * Vector3(r.randf_range(-0.42, 0.42), 0.0, sira + r.randf_range(-0.42, 0.42))
		t.origin.y = yuk.call(t.origin.x, t.origin.z)
		var boy := r.randf_range(0.94, 1.05)
		t.basis = t.basis * Basis(Vector3.UP, r.randf_range(-0.24, 0.24) + (r.randf_range(0.6, 1.4) * signf(r.randf() - 0.5) if r.randf() < 0.10 else 0.0)) * Basis.from_scale(Vector3(boy, boy, boy))
		men[i][0] = t


## Atış çentiği: tek fırça darbesi (eski kutunun yeri, boyu ve eğimi). false: yazı tipi yok, eski kutu çizilsin
static func cizik(ebeveyn: Node3D, yer: Vector3, isabet: bool) -> bool:
	if not var_mi() or not ResourceLoader.exists(YAZI):
		return false
	var l := Label3D.new()
	l.text = "I"
	l.font = load(YAZI)
	l.font_size = 128
	l.pixel_size = 0.34 / (0.72 * 128.0)
	l.modulate = Color("c2402c") if isabet else Color("e6dfcc")
	l.outline_size = 0
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.double_sided = false
	l.position = yer + Vector3(0, 0, 0.004)
	l.rotation_degrees = Vector3(0, 0, 8)
	ebeveyn.add_child(l)
	return true


# ---------------------------------------------------------------- canlı kap

## Mevzinin kabı: topun köküyle birlikte kurulur ama geri tepmeyi izlemez; halatı ve bocurgatı Screen'in açısına bağlar;
## göğün rengi değişince ortam ışığını tazeler; meşaleleri akşam ve gece yakar.
class Kok extends Node3D:
	var ekran: Node3D
	var siper: MeshInstance3D
	var siper_uzak: MeshInstance3D
	var halat: MultiMeshInstance3D
	var dugum: MultiMeshInstance3D
	var tambur: MultiMeshInstance3D
	var isiklar: Array = []
	var tunc: ShaderMaterial           # dev namlunun malzemesi
	var basma: StaticBody3D            # kişilerin bastığı yüz; oyuncu saymaz
	var _aci := -9.0
	var _boy0 := 0.0
	var _imza := 0
	var _say := 0
	var _alev: Array[Node3D] = []
	var _isik: Array[OmniLight3D] = []
	var _gun := -1.0
	var _aksam := 0.0
	var bolum: Node = null
	var sur_mal: Callable                # sur_golge_mal
	var yara_mal: Callable               # sur_yara_mal
	var yara_ag: Mesh
	var ova_mal: Callable                # ova_leke_mal
	var hepsi_mal: Callable              # kitin bütün malzemeleri
	var leke := 0.0
	var _ova_m: ShaderMaterial           # ovanın ortak malzemesi: ikinci geçişi biz takar, çıkarken sökeriz
	var moloz_mal: Callable              # moloz_malzeme
	var ates_mal: Callable               # sur_ates_mal
	var sur_gece: ShaderMaterial = null  # gece geçişi (ateş yerleri okununca dolar)
	var sirik: Callable                  # sacayağın kazığı (bat_depo'dan)
	var agac_mal: Material
	var kalabalik: Callable              # kalabalik_giydir (iç sınıf dıştaki işlevi çağıramaz)
	var bezler: Array[ShaderMaterial] = []
	const ESKI_GUNES := Vector3(-48, 150, 0)       # LandWalls.make_day'in güneşi
	const GUNES := Vector3(-34, -50, 0)
	var gunes: DirectionalLight3D
	var gokler: Array[MeshInstance3D] = []
	var ates: Node3D
	var esyalar: Array[ShaderMaterial] = []        # mevzi_kod türevleri (taban yüksekliği)
	var yerler: Array[ShaderMaterial] = []
	var kisik := 1.0                   # meşalelerin kısılması (1 tam, 0 sönük)
	const AKSAM_ACI := 17.0            # derece: akşam güneşinin yüksekliği
	const PUS_GUN := 0.00060           # gündüz pus yoğunluğu (surun kendisi 130 m ötede)

	func _ready() -> void:
		var g := get_parent() as Node3D
		global_transform = g.global_transform

	func _process(_d: float) -> void:
		if basma != null:
			var o := get_tree().get_first_node_in_group("player") as PhysicsBody3D
			if o != null:
				o.add_collision_exception_with(basma)
				basma = null
		guncelle(false)

	func _exit_tree() -> void:
		if bolum != null:
			_sur_deger(Color.WHITE)
		if _ova_m != null:
			_ova_m.next_pass = null
		Nature.grass_material().set_shader_parameter("kuru", 0.0)
		Nature.grass_material().set_shader_parameter("gece", 0.0)      # ortak malzeme: sonraki bölüm eski hâlinde başlar

	func guncelle(hepsi: bool) -> void:
		var g := get_parent() as Node3D
		if is_inside_tree():
			# yer yalnız gerçekten taşınınca izlenir (sahne kurulurken ova kayması); 77 cm'lik geri tepme mevziyi oynatmaz
			if global_position.distance_to(g.global_position) > 1.5 or global_basis.z.dot(g.global_basis.z) < 0.999:
				global_transform = g.global_transform
			_say += 1
			if _say in [30, 200]:          # sonradan kurulan gövdeler de ışığı ve bulut gölgesini alsın
				_imza = 0
			if _say % 6 == 1 or hepsi:
				_ortam()
			if bolum != null and _say in [8, 40, 160, 600]:      # sonradan gelen kalabalık da giyinsin
				kalabalik.call(bolum)
		if ekran != null and absf(ekran.rotation.x - _aci) > 0.0002:
			_aci = ekran.rotation.x
			_kur()

	func _kur() -> void:
		var s := Transform3D(Basis(Vector3.RIGHT, _aci), MENTESE)
		siper.transform = s
		if siper_uzak != null:
			siper_uzak.transform = s
		for i in 2:
			var yan := Vector3(1.0 if i == 0 else -1.0, 1, 1)
			var p := MAKARA * yan
			var h := s * (HALKA * yan)
			var v := h - p
			var boy := v.length()
			if _boy0 == 0.0:
				_boy0 = boy
			var y := -v / boy
			var x := y.cross(Vector3.BACK).normalized()
			var b := Basis(x, y, x.cross(y))
			for k in HALAT_N:
				halat.multimesh.set_instance_transform(i * HALAT_N + k, Transform3D(Basis(b.x, b.y * boy / HALAT_N, b.z), p + v * (float(k) / HALAT_N)))
			dugum.multimesh.set_instance_transform(i, Transform3D(b, h))
			tambur.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, (boy - _boy0) / TAMBUR_R), BOCURGAT * yan))

	func _ortam() -> void:
		var env: Environment = null
		var w := get_world_3d()
		var kam := get_viewport().get_camera_3d()
		if kam != null and kam.environment != null:
			env = kam.environment
		elif w != null:
			env = w.environment if w.environment != null else w.fallback_environment
		if env == null:
			return
		var ust := env.ambient_light_color
		var uf := ust
		if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
			ust = (env.sky.sky_material as ProceduralSkyMaterial).sky_top_color
			uf = (env.sky.sky_material as ProceduralSkyMaterial).sky_horizon_color
		if bolum != null and _gun > 0.5:
			var sr := env.fog_light_color.srgb_to_linear() * env.fog_light_energy
			(sur_mal.call() as ShaderMaterial).set_shader_parameter("sis", Vector4(sr.r, sr.g, sr.b, env.fog_density if env.fog_enabled else 0.0))
			(yara_mal.call() as ShaderMaterial).set_shader_parameter("sis", Vector4(sr.r, sr.g, sr.b, env.fog_density if env.fog_enabled else 0.0))
		var im := hash([env.get_instance_id(), ust, uf, env.ambient_light_energy, env.tonemap_exposure, env.glow_enabled, env.adjustment_enabled,
			env.adjustment_color_correction != null and env.adjustment_color_correction.has_meta("b40_egri")])
		_gunes_cevir()
		if im == _imza:
			return
		_imza = im
		var golge := false
		for l in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
			golge = golge or ((l as DirectionalLight3D).shadow_enabled and (l as DirectionalLight3D).is_visible_in_tree())
		ISIK.ortam(env, Color("94805e"), golge)
		_gun = smoothstep(0.30, 0.46, ust.get_luminance())
		var aksam := clampf((uf.r - uf.b) * 2.4, 0.0, 1.0)
		ISIK.saat(Vector3(0.84, 1.00, 1.36).lerp(Vector3(0.62, 0.64, 0.98), aksam), lerpf(1.28, 2.4, aksam))
		_aksam = aksam
		_hava(env, aksam)
		ISIK.tazele(env)                 # _hava pusu seyreltti: ortak ışığın sis değeri eskisinde kalınca uzaktaki bölük ve sur soluyordu
		if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
			var ay: DirectionalLight3D = null
			for l in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
				if (l as DirectionalLight3D).is_visible_in_tree() and (ay == null or (l as DirectionalLight3D).shadow_enabled):
					ay = l
			_gok(ust, uf, ay)
		for m: ShaderMaterial in yerler:
			m.set_shader_parameter("kabarti", lerpf(1.0, 0.42, aksam))
		for m: ShaderMaterial in esyalar:
			m.set_shader_parameter("taban", global_position.y)
		for m: Variant in hepsi_mal.call():          # bulut gölgesi: bütün gövdeler aynı lekeyi okur; alçak akşam güneşinde hafif
			if m is ShaderMaterial:
				(m as ShaderMaterial).set_shader_parameter("merkez", Vector2(global_position.x, global_position.z))
				(m as ShaderMaterial).set_shader_parameter("leke_g", leke * lerpf(1.0, 0.45, aksam))
		for m: ShaderMaterial in esyalar + yerler:
			m.set_shader_parameter("gok_yon", Vector3(0.36, 0.12, -0.30).lerp(Vector3(-0.34, 0.10, 0.46), aksam))
		for m: ShaderMaterial in bezler:
			m.set_shader_parameter("bez_gece", lerpf(0.52, 1.0, _gun) if aksam < 0.5 else 1.0)
		if tunc != null:                 # gece gök tuncun sırtında soğuk bir çizgi bırakır: siluet karanlıktan ayrılır
			tunc.set_shader_parameter("golge_yon", Vector3(0.74, 0.25, -0.62).lerp(Vector3(-0.58, 0.18, 0.79), aksam).normalized())
			tunc.set_shader_parameter("yans", lerpf(2.6, 1.22, _gun) if aksam < 0.5 else 1.0)
		kis(kisik)

	## Oyuncunun mevzide olduğu bölümlerin havası. Gündüz: karşı surun önündeki bej pus seyrek ve mavi (güneşli yüz ile gölge yüz
	## ayrılsın). Akşam: güneş turuncu kalır, ortam mor-maviye çekilir (ten, tunç ve ahşap tek turuncuya batmasın).
	func _hava(env: Environment, aksam: float) -> void:
		var b: Node = self
		while b != null and not String(b.scene_file_path).get_file().get_basename() in ["chapter20o", "chapter28o", "chapter32o", "chapter37o"]:
			b = b.get_parent()
		if b == null:
			return
		Nature.grass_material().set_shader_parameter("gece", 1.0 - _gun if aksam < 0.5 else 0.0)
		Nature.grass_material().set_shader_parameter("kuru", 0.18)
		if _gun < 0.2 and aksam < 0.5:
			_yildiz(b)
			if not b.has_meta("b40_ates"):
				b.set_meta("b40_ates", true)
				_sur_ates.call_deferred(b)
			if String(b.scene_file_path).get_file() == "chapter32o.tscn" and not has_meta("nobet"):
				set_meta("nobet", true)
				_nobet.call_deferred(b)
		bolum = b
		_egri(env, aksam)
		# sur dümdüz mavi-gri şeritti: taşın tabanı ılık ve açık, gölge yüz havayla soğuk kalır (yalnız bu dört bölüm; çıkarken geri)
		var sg: ShaderMaterial = sur_mal.call()
		_sur_deger(Color(1.0, 1.0, 1.0).lerp(Color(1.38, 1.19, 0.88), _gun * (1.0 - aksam)), sg if maxf(_gun, aksam) > 0.5 else sur_gece)
		sg.set_shader_parameter("guc", lerpf(1.0, 0.55, aksam))
		sg.set_shader_parameter("yara", 0.0 if String(b.scene_file_path).get_file() == "chapter28o.tscn" else 1.0)
		sg.set_shader_parameter("orta_x", global_position.x)
		sg.set_shader_parameter("isik_k", Vector3(0.92, 0.90, 0.86).lerp(Vector3(0.80, 0.52, 0.44), aksam))
		sg.set_shader_parameter("golge_r", Color("33353c").lerp(Color("5a4a66"), aksam))
		sg.set_shader_parameter("isik_r", Color("cbb994").lerp(Color("d89a72"), aksam))
		var ym: ShaderMaterial = yara_mal.call()          # yaranın içi duvarla aynı ışıkta; gece yalnız göğün soluğu
		var gn := maxf(_gun, aksam)
		ym.set_shader_parameter("isik_k", Vector3(1.05, 0.98, 0.86).lerp(Vector3(0.80, 0.52, 0.44), aksam) * gn)
		ym.set_shader_parameter("gok_k", Vector3(0.045, 0.055, 0.085).lerp(Vector3(0.31, 0.33, 0.38).lerp(Vector3(0.30, 0.22, 0.34), aksam), gn))
		if not b.has_meta("b40_kule"):
			b.set_meta("b40_kule", true)
			_sur_kuleler.call_deferred(b)
			_sacayak.call_deferred(b)
		if not b.has_meta("b40_duman"):
			b.set_meta("b40_duman", true)
			_duman_sutun.call_deferred(b)
		if _gun > 0.95 and aksam < 0.1:
			for l in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
				if (l as DirectionalLight3D).shadow_enabled and (l as DirectionalLight3D).rotation_degrees.is_equal_approx(ESKI_GUNES):
					gunes = l
			_gunes_cevir()
		for l in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
			var gl := l as DirectionalLight3D
			if gl.shadow_enabled and gl.is_visible_in_tree():
				var yn := -gl.global_basis.z
				sg.set_shader_parameter("gunes", -yn)
				ym.set_shader_parameter("gunes", -yn)
				for g in get_tree().get_nodes_in_group("b40_yergolge"):
					var gm := (g as MultiMeshInstance3D).material_override as ShaderMaterial
					gm.set_shader_parameter("yon", yn / maxf(-yn.y, 0.30))
					gm.set_shader_parameter("guc", 0.55 * _gun)
				break
		if not env.fog_enabled:
			return
		if aksam > 0.9:
			if env.ambient_light_color.is_equal_approx(Color("c8a090")):
				env.ambient_light_color = Color("7284d2")
				env.ambient_light_energy = 0.74
				env.fog_light_color = Color("b88a96")
				# 10°'lik güneş yan sepetlerin ardında kalıyor, mevzinin içi baştan başa gölgedeydi: 17°'de sepetlerin üstünden aşar, uzun gölge düşer
				for l in get_tree().root.find_children("*", "DirectionalLight3D", true, false):
					var g := l as DirectionalLight3D
					if g.shadow_enabled and absf(g.rotation_degrees.x + 10.0) < 0.5:
						g.rotation_degrees.x = -AKSAM_ACI
						g.light_energy *= 1.12
		elif _gun > 0.95 and aksam < 0.1 and env.fog_density > PUS_GUN + 0.00001 and env.fog_density < 0.03:
			env.fog_density = PUS_GUN
			env.fog_light_color = Color("94a9c2")          # Haliç göğünün ufuk pusu (IstGok.sis_renk)
			if env.has_meta("is_pus"):              # ortak ışığın gündüz pusu payı bunun üstüne bir daha binmesin
				(env.get_meta("is_pus") as Array)[1] = PUS_GUN

	## Gündüz karesi soluktu (siyah noktası 47/255, tunç, ahşap ve toprak aynı orta tonda): Look'un renk eğrisinin üstüne yumuşak
	## S eğrisi. Ortam nesnesi bölümle birlikte gider; kalite değişince Look kendi eğrisini yazar, burası yeniden biner.
	const EGRI := [[0.0, 0.0], [0.06, 0.036], [0.12, 0.080], [0.20, 0.148], [0.30, 0.243], [0.42, 0.375], [0.55, 0.527], [0.65, 0.647], [0.75, 0.764],
		[0.86, 0.884], [0.94, 0.955], [1.0, 1.0]]

	const EGRI_GECE := [[0.0, 0.0], [0.05, 0.046], [0.10, 0.098], [0.20, 0.208], [0.30, 0.335], [0.42, 0.490], [0.55, 0.635], [0.70, 0.780], [0.85, 0.900], [1.0, 1.0]]

	func _egri(env: Environment, aksam: float) -> void:
		var simdi := env.adjustment_color_correction as GradientTexture1D
		if not env.adjustment_enabled or simdi == null or simdi.gradient == null:
			return
		var gece := _gun < 0.2 and aksam < 0.5
		var kip := "gece" if gece else "aksam" if aksam > 0.5 else "gun"       # 37o geceden sabaha döner: eğri hep ilkinden yeniden kurulur
		if simdi.get_meta("b40_egri", "") == kip:
			return
		var ilk: Gradient = simdi.get_meta("b40_ilk", simdi.gradient)
		var guc := 0.85 if kip == "aksam" else 1.0
		var g := Gradient.new()
		var nx := PackedFloat32Array()
		var nr := PackedColorArray()
		for i in 25:
			var c := ilk.sample(i / 24.0)
			nx.append(i / 24.0)
			nr.append(Color(_egri_y(c.r, guc, gece), _egri_y(c.g, guc, gece), _egri_y(c.b, guc, gece)))
		g.offsets = nx
		g.colors = nr
		var t := GradientTexture1D.new()
		t.gradient = g
		t.width = 256
		t.set_meta("b40_egri", kip)
		t.set_meta("b40_ilk", ilk)
		env.adjustment_color_correction = t

	func _egri_y(x: float, guc: float, gece: bool) -> float:
		var e: Array = EGRI_GECE if gece else EGRI
		for i in e.size() - 1:
			if x <= e[i + 1][0]:
				return lerpf(x, remap(x, e[i][0], e[i + 1][0], e[i][1], e[i + 1][1]), guc)
		return x

	func _sur_deger(r: Color, gecis: ShaderMaterial = null) -> void:
		var mats: Variant = (load("res://scripts/world/ist/sur_doku.gd") as GDScript).get("_mats")
		if not mats is Dictionary:
			return
		for k: String in mats:             # yakın parça, uzak parça: hepsi kara suru taşı; biri dışarıda kalınca duvarda dikey ton dikişi oluyordu
			if not k.begins_with("0|"):
				continue
			var m := mats[k] as ShaderMaterial
			if not m.has_meta("b40_renk"):
				m.set_meta("b40_renk", m.get_shader_parameter("renk"))
			var t: Color = m.get_meta("b40_renk")
			m.set_shader_parameter("renk", Color(t.r * r.r, t.g * r.g, t.b * r.b, t.a))
			m.next_pass = gecis

	## Kule kutuları (x0, x1, ön yüz, tepe) sur setinden okunur: ikinci geçiş duvara düşen gölgeyi bunlarla bulur
	func _sur_kuleler(b: Node) -> void:
		await _yerles()
		var sur: Object = b.get("sur") as Object
		if sur == null or bool(sur.get("eski_mi")):
			return
		var d: Dictionary = sur.get("d")
		var mz: Variant = (load("res://scripts/world/ist/sur_gorunus.gd") as GDScript).get("_moloz")
		if mz is Dictionary:
			for n in b.find_children("*", "MeshInstance3D", true, false):
				var y := n as MeshInstance3D
				if y.mesh == null:
					continue
				if (y.material_override != null and y.material_override in (mz as Dictionary).values()) or String(y.name) in ["HendekRampa", "Toprak_GedikMolozRampa"]:
					y.material_override = moloz_mal.call()
				for si in y.mesh.get_surface_count():
					if y.get_surface_override_material(si) != null and y.get_surface_override_material(si) in (mz as Dictionary).values():
						y.set_surface_override_material(si, moloz_mal.call())
		for n in b.find_children("*", "MeshInstance3D", true, false):          # ovanın kendi yüzü (tek ağ): aynı bulut gölgesi ikinci geçişle
			var ov := n as MeshInstance3D
			if ov.mesh != null and ov.get_aabb().size.x > 900.0 and ov.get_aabb().size.z > 500.0 and ov.material_override is ShaderMaterial:
				_ova_m = ov.material_override
				if _ova_m.next_pass == null:
					_ova_m.next_pass = ova_mal.call()
		var L: Array = []
		for k in 2:
			for tx: float in (sur.ic_kuleler() if k == 0 else sur.dis_kuleler_kurulu()):
				var arka: float = sur.ic_sur_z1() if k == 0 else sur.dis_sur_z1()
				var en := float(d["TW"] if k == 0 else d["OTW"]) * 0.5
				var tepe: Vector3 = sur.ic_kule_tepe(tx) if k == 0 else sur.dis_kule_tepe(tx)
				L.append([absf(tx - global_position.x), Vector4(tx - en, tx + en, arka + float(d["TP"] if k == 0 else d["OTP"]), tepe.y + 1.4), arka])
		L.sort_custom(func(p: Array, q: Array) -> bool: return p[0] < q[0])
		var kv: Array[Vector4] = []
		var av := PackedFloat32Array()
		for i in 24:
			kv.append(L[i][1] if i < L.size() else Vector4.ZERO)
			av.append(L[i][2] if i < L.size() else 0.0)
		var m: ShaderMaterial = sur_mal.call()
		m.set_shader_parameter("kule", kv)
		m.set_shader_parameter("arka", av)
		m.set_shader_parameter("adet", mini(L.size(), 24))
		m.set_shader_parameter("dip", global_position.y)
		if yara_ag == null or String(b.scene_file_path).get_file() == "chapter28o.tscn":      # 11-12 Nisan'da sur henüz sağlam
			return
		var ye := Vector3(global_position.x, (sur.teras()["y"] as float), sur.dis_sur_z1())
		(yara_mal.call() as ShaderMaterial).set_shader_parameter("yer", ye)
		var yi := MeshInstance3D.new()
		yi.name = "SurYara"
		yi.mesh = yara_ag
		yi.material_override = yara_mal.call()
		yi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		yi.ignore_occlusion_culling = true
		b.add_child(yi)
		yi.global_position = ye

	## 32o: Kadri'nin kazanı ateşin üstünde boşlukta duruyordu; üç kazık çatılıp zincirle asılır (yalnız görünüş)
	func _sacayak(b: Node) -> void:
		if not "KADRI_POT" in b:
			return
		var kok := Node3D.new()
		kok.name = "KazanSacayak"
		kok.position = b.get("KADRI_POT")
		b.add_child(kok)
		var agac: Mesh = sirik.call()
		var ab := agac.get_aabb() if agac != null else AABB()
		var demir := StandardMaterial3D.new()
		demir.albedo_color = Color("2b2622")
		demir.roughness = 0.75
		for i in 3:
			var a := deg_to_rad(78.0 + i * 120.0)
			var ayak := Vector3(cos(a) * 1.22, -0.10, sin(a) * 1.22)
			var uc := Vector3(-cos(a) * 0.10, 2.52, -sin(a) * 0.10)
			var y := (uc - ayak).normalized()
			var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
			if agac != null:
				var mi := MeshInstance3D.new()
				mi.mesh = agac
				mi.material_override = agac_mal
				var s := (uc - ayak).length() / ab.size.y
				mi.transform = Transform3D(Basis(x * s * 1.15, y * s, x.cross(y) * s * 1.15), ayak - y * ab.position.y * s)
				kok.add_child(mi)
			var c := MeshInstance3D.new()             # kulptan kazanın ağzına inen demir çubuk
			var cy := CylinderMesh.new()
			var ust := Vector3(0, 1.42, 0)
			var alt := Vector3(cos(a + 1.0) * 0.57, 0.88, sin(a + 1.0) * 0.57)
			cy.top_radius = 0.014
			cy.bottom_radius = 0.014
			cy.height = (ust - alt).length()
			cy.radial_segments = 6
			c.mesh = cy
			c.material_override = demir
			var cyy := (ust - alt).normalized()
			var cxx := cyy.cross(Vector3.FORWARD if absf(cyy.z) < 0.9 else Vector3.RIGHT).normalized()
			c.transform = Transform3D(Basis(cxx, cyy, cxx.cross(cyy)), (ust + alt) * 0.5)
			kok.add_child(c)
		var z := MeshInstance3D.new()
		var zc := CylinderMesh.new()
		zc.top_radius = 0.018
		zc.bottom_radius = 0.018
		zc.height = 0.96
		zc.radial_segments = 6
		z.mesh = zc
		z.material_override = demir
		z.position = Vector3(0, 1.88, 0)
		kok.add_child(z)

	## Gündüz güneşi surun ARKASINDAN geliyordu: sur bütün mevzi karelerinde gölge yüzünü gösteriyor (düz mavi şerit), siperliğin içi ve
	## topun kuyruğu hep loş kalıyordu. Sol arkadan (batı) alçalır: sur yalayarak aydınlanır, kuleler hacim kazanır, gölgeler sağa uzar.
	func _gunes_cevir() -> void:
		if gunes != null and is_instance_valid(gunes) and gunes.rotation_degrees.is_equal_approx(ESKI_GUNES):
			gunes.rotation_degrees = GUNES
			gunes.light_color = Color("ffeccd")
			gunes.light_energy *= 1.12

	## Sahne kurulurken ova (ve mevzi) yerine kayar; ona göre konan şeyler kaymanın bitmesini bekler
	func _yerles() -> void:
		for i in 14:
			await get_tree().process_frame

	## Gece: kule tepelerinde ve sur yolunda ateş (toplayarak çizilen hale + kule yüzüne vuran ışık): surun silueti göğe karışmasın
	func _sur_ates(b: Node) -> void:
		await _yerles()
		var sur: Object = b.get("sur") as Object
		if sur == null or bool(sur.get("eski_mi")) or not b is Node3D:
			return
		var L: Array = []
		var r := RandomNumberGenerator.new()
		r.seed = 71
		for k in 2:
			for tx: float in (sur.ic_kuleler() if k == 0 else sur.dis_kuleler_kurulu()):
				if absf(tx - global_position.x) > 170.0:
					continue
				var t: Vector3 = sur.ic_kule_tepe(tx) if k == 0 else sur.dis_kule_tepe(tx)
				var on: float = (2.0 * t.z - (sur.ofs as Vector3).z) if k == 0 else t.z + 3.2
				if r.randf() < (0.72 if k == 0 else 0.45):
					L.append([Vector3(tx + r.randf_range(-2.0, 2.0), t.y + 1.7, on - 0.4), 10.0 if k == 0 else 7.5, 1.0, 1.0])
					L.append([Vector3(tx, t.y - 1.6, on + 1.6), 16.0 if k == 0 else 11.0, 0.0, 0.26])
		var kx := []                     # sur yolundaki ateşler: birbirine 9 m'den yakın düşmez, kulenin yüzüne gelmez (yan yana ikisi göz gibi bakıyordu)
		for tx: float in sur.ic_kuleler():
			kx.append(tx)
		var yol := 0
		for i in 60:
			var x := global_position.x + r.randf_range(-120.0, 120.0)
			if yol >= 9 or kx.any(func(v: float) -> bool: return absf(v - x) < 9.0):
				continue
			kx.append(x)
			yol += 1
			L.append([Vector3(x, sur.ic_yol_y() + 1.5, sur.ic_sur_z1() - 0.3), 6.0, 1.0, 0.8])
			L.append([Vector3(x, sur.ic_yol_y() - 2.0, sur.ic_sur_z1() + 1.2), 10.0, 0.0, 0.20])
		for q: Vector2 in [Vector2(-34, -58), Vector2(-21, -72), Vector2(1, -68), Vector2(-66, -60)]:      # ovada siperlerin gece ateşleri: alev ve yere vuran ışık
			var yk := Vector3(global_position.x + q.x, global_position.y, global_position.z + q.y)
			L.append([yk + Vector3(0, 0.55, 0), 3.6, 1.0, 1.0])
			L.append([yk + Vector3(0, 0.30, 0), 17.0, 0.0, 0.55, true])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = QuadMesh.new()
		mm.instance_count = L.size()
		for i in L.size():
			var bs := Basis(Vector3.RIGHT, -PI * 0.5) if L[i].size() > 4 else Basis()
			mm.set_instance_transform(i, Transform3D(bs.scaled(Vector3.ONE * float(L[i][1])), L[i][0]))
			mm.set_instance_color(i, Color(1.0, 0.52, 0.20) * float(L[i][3]) + Color(0, 0, 0, float(L[i][2])))
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
varying vec2 c;
varying float tit;
void vertex() {
	c = UV * 2.0 - 1.0;
	float n = float(INSTANCE_ID);
	tit = 0.86 + 0.09 * sin(TIME * 7.3 + n * 2.1) + 0.05 * sin(TIME * 17.0 + n * 5.0);
	if (COLOR.a > 0.5) {
		float s = length(MODEL_MATRIX[0].xyz);
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(INV_VIEW_MATRIX[0].xyz * s, 0.0), vec4(INV_VIEW_MATRIX[1].xyz * s, 0.0), vec4(INV_VIEW_MATRIX[2].xyz * s, 0.0), MODEL_MATRIX[3]);
	}
	vec4 g0 = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 g1 = PROJECTION_MATRIX * vec4(g0.xyz * 0.86, 1.0);          // hale mazgal ve kule kenarında cetvelle kesiliyordu: derinliği öne alınır
	POSITION = PROJECTION_MATRIX * g0;
	POSITION.z = g1.z / g1.w * POSITION.w;
}
void fragment() {
	float h = max(1.0 - length(c), 0.0);
	vec2 a = vec2(c.x * mix(1.25, 3.4, clamp(-c.y * 6.0, 0.0, 1.0)), c.y < 0.0 ? c.y * 0.52 : c.y * 1.25);      // çekirdek yuvarlak değil, yukarı incelen alev
	float cek = 1.0 - smoothstep(0.055, 0.105, length(a));
	float pr = COLOR.a > 0.5 ? h * h * h * 0.80 + cek * 1.5 : h * h;
	ALBEDO = mix(COLOR.rgb, vec3(1.0, 0.78, 0.38) * COLOR.a, cek * COLOR.a) * pr * tit;
}"""
		var kay: Array[Vector4] = []
		for q: Array in L:
			if float(q[2]) < 0.5 and q.size() < 5 and kay.size() < 24:       # kule ateşleri başta: sığmayan sur yolu ateşidir
				var kule_mi := float(q[3]) > 0.23
				kay.append(Vector4(q[0].x, q[0].y + 1.0, q[0].z + (1.6 if kule_mi else 0.8), 12.0 if kule_mi else 7.5))
		var adet := kay.size()
		while kay.size() < 24:
			kay.append(Vector4.ZERO)
		sur_gece = ates_mal.call()
		sur_gece.set_shader_parameter("ates", kay)
		sur_gece.set_shader_parameter("adet", adet)
		if _gun < 0.3 and _aksam < 0.5:
			_sur_deger(Color.WHITE, sur_gece)
		var m := ShaderMaterial.new()
		m.shader = sh
		var n := MultiMeshInstance3D.new()
		n.name = "SurAtes"
		n.multimesh = mm
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(n)
		ates = n
		ates.visible = _gun < 0.3 and _aksam < 0.5

	## Kuşatmanın dumanı: surun ardında yanan yerlerden kalın koyu sütunlar, sur dibinde barut dumanı, ordugâhta ince ateş dumanı; hepsi yükselir,
	## rüzgârla yatar, dağılır. Sur boyuna da iri bulut gölgeleri düşer (tek değerde uzanan yüz bölünsün). Tek çoklu çizim; nişan hattı (|x| < 34) boş.
	func _duman_sutun(b: Node) -> void:
		await _yerles()
		if not is_inside_tree() or not ResourceLoader.exists(YOL + "bat_duman.webp"):
			return
		var L: Array = []
		var r := RandomNumberGenerator.new()
		r.seed = 1953
		# x, z, yükseklik, dip eni, tepe eni, saydamlık, ton (0 is karası … 1 barut beyazı), yatıklık
		for q: Array in [[-118, -152, 62, 7, 34, 0.62, 0.10, 0.75], [78, -158, 74, 8, 40, 0.60, 0.06, 0.80], [172, -146, 54, 6, 30, 0.55, 0.16, 0.7], [-230, -165, 84, 9, 46, 0.55, 0.12, 0.7],
				[62, -66, 19, 5, 17, 0.42, 0.92, 1.3], [-58, -62, 17, 5, 16, 0.40, 0.95, 1.4], [118, -60, 21, 6, 20, 0.40, 0.88, 1.3], [-140, -70, 20, 6, 20, 0.40, 0.90, 1.2],
				[-96, 26, 24, 1.2, 8, 0.34, 0.70, 0.9], [-150, 60, 30, 1.6, 10, 0.34, 0.62, 0.9]]:
			for i in 13:
				L.append([Vector3(q[0], 0.0, q[1]), Vector3(q[3], q[4], q[2]), Color(float(i % 4) + 0.1, (i + r.randf() * 0.7) / 13.0, q[5], q[6]), float(q[7])])
		# gece ufku cetvelle çizilmiş gibi kesiliyordu: ovanın ucunda alçak sis bankası (gündüz yok)
		for q: Array in [[-330, -30, 300], [-300, -150, 260], [-310, 90, 280], [330, -20, 300], [300, 110, 280], [-20, 330, 420]]:
			L.append([Vector3(q[0], 3.0, q[1]), Vector3(q[2], 24.0, 1.0), Color(r.randi() % 4 + 0.1, 0.0, 0.62, -2.0), 0.0])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true
		mm.mesh = QuadMesh.new()
		mm.instance_count = L.size()
		for i in L.size():
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(L[i][1]), L[i][0]))
			mm.set_instance_custom_data(i, L[i][2])
			mm.set_instance_color(i, Color(float(L[i][3]) * 0.5, 0, 0, 1))
		var n := MultiMeshInstance3D.new()
		n.name = "DumanSutun"
		n.multimesh = mm
		n.material_override = _sutun_mal()
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3(-480, -12, -200), Vector3(960, 130, 540))
		add_child(n)

	static func _sutun_mal() -> ShaderMaterial:
		var s := Shader.new()
		s.code = """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://scripts/shaders/isik.gdshaderinc"
uniform sampler2D renk : source_color, filter_linear_mipmap;
varying vec4 ek;
varying float t;
varying float uz;
varying vec2 don;
void vertex() {
	ek = INSTANCE_CUSTOM;
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 b = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 w;
	if (ek.w < 0.0) {
		t = 0.0;
		don = vec2(1.0, 0.0);
		w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		if (ek.w < -1.5) {
			vec3 sag = normalize(cross(vec3(0.0, 1.0, 0.0), normalize(CAMERA_POSITION_WORLD - o)));
			w = o + sag * VERTEX.x * b.x + vec3(0.0, VERTEX.y * b.y, 0.0);
		}
	} else {
		t = fract(ek.y + TIME * 0.0085);
		float en = mix(b.x, b.y, pow(t, 0.8));
		o += vec3(COLOR.r * 2.0 * b.z * pow(t, 1.45) + sin(t * 9.0 + ek.y * 20.0) * en * 0.10, b.z * t + b.x * 0.25, 0.0);
		vec3 sag = normalize(cross(vec3(0.0, 1.0, 0.0), normalize(CAMERA_POSITION_WORLD - o)));
		w = o + sag * VERTEX.x * en * 1.25 + vec3(0.0, VERTEX.y * en, 0.0);
		float a = ek.y * 40.0 + TIME * 0.02;
		don = vec2(cos(a), sin(a));
	}
	uz = distance(w, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(w, 1.0));
}
void fragment() {
	float gc = clamp((is_t0.y - 1.0) * 4.0, 0.0, 1.0);
	vec2 q = UV - 0.5;
	float kn = 1.0 - smoothstep(0.55, 1.0, length(q) * 2.0);
	if (ek.w < -1.5) {
		ALBEDO = cik(mix(is_sis.rgb, is_ust.rgb * 0.55, 0.5) * is_t0.x);
		ALPHA = gc * ek.z * smoothstep(0.0, 0.5, 1.0 - abs(q.x) * 2.0) * smoothstep(0.0, 0.9, 1.0 - abs(q.y) * 2.0);
	} else if (ek.w < 0.0) {                            // bulut gölgesi: surun yüzünde kenarı eriyen loş leke
		vec2 k = vec2(mod(floor(ek.x), 2.0), floor(ek.x * 0.5));
		float g = textureLod(renk, (clamp(UV, 0.05, 0.95) + k) * 0.5, 4.0).a;
		ALBEDO = cik(mix(is_ust.rgb, is_alt.rgb, 0.6) * 0.14 * is_t0.x);
		ALPHA = ek.z * 0.62 * smoothstep(0.0, 0.55, (1.0 - abs(q.x) * 2.0)) * smoothstep(0.0, 0.5, (1.0 - abs(q.y) * 2.0)) * mix(0.55, 1.0, g) * (1.0 - gc);
	} else {
		vec2 k = vec2(mod(floor(ek.x), 2.0), floor(ek.x * 0.5));
		vec2 u = vec2(q.x * don.x - q.y * don.y, q.x * don.y + q.y * don.x);
		float a = textureLod(renk, (clamp(u + 0.5, 0.04, 0.96) + k) * 0.5, 1.5).a;
		float isikli = clamp(0.62 + 1.1 * (0.5 - UV.y) - 0.5 * q.x + 0.35 * (a - 0.5), 0.0, 1.4);      // güneş sol üstten: topağın üstü açık, altı loş
		vec3 gok = is_ust.rgb * 0.95 + is_alt.rgb * 0.35;
		vec3 c = gok * mix(mix(0.13, 0.42, t), 1.0, ek.w) * mix(0.62, 1.15, isikli);
		vec3 g = is_sis.rgb * mix(0.55, 0.95, ek.w) + vec3(1.0, 0.38, 0.10) * 0.20 * (1.0 - ek.w) * exp(-t * 7.0) * (1.0 - UV.y * 0.3);
		c = mix(c, is_sis.rgb, is_sispay(uz) * 0.6);
		ALBEDO = cik(mix(c, g, gc) * is_t0.x);
		ALPHA = a * kn * ek.z * smoothstep(0.0, 0.05, t) * pow(1.0 - t, 0.75) * mix(1.0, 0.75, gc);
	}
}
"""
		var m := ShaderMaterial.new()
		m.shader = s
		m.set_shader_parameter("renk", load(YOL + "bat_duman.webp"))
		m.render_priority = 1
		return m

	## 32o'nun gece mevzisinde tek topçu vardı, yer terk edilmiş duruyordu: iki nöbetçi (oyuncunun yolunun dışında, replikleri yok)
	func _nobet(b: Node) -> void:
		await _yerles()
		if not is_inside_tree():
			return
		for q: Array in [[Vector3(8.35, 0, -0.9), -115.0, "bork", "b3262d", "handspike", Vector3(0.12, 0.0, 0.42)], [Vector3(9.55, 0, -2.1), 20.0, "turban", "6a4a3a", "rammer", Vector3(-0.30, 0.0, 0.52)]]:
			var a := Soldier.new(Color(q[3] as String), "stand", q[2])
			b.add_child(a)
			a.global_position = global_transform * (q[0] as Vector3)
			a.rotation.y = deg_to_rad(q[1])
			a.give_tool(q[4], {"aim": q[5]})

	## Gece göğü: ortak yıldızlar iri kar tanesi gibi eşit boydaydı; boyları yarıya iner, çoğu sönük, birkaçı parlak
	func _yildiz(kok: Node) -> void:
		for n in kok.find_children("*", "MultiMeshInstance3D", true, false):
			if n.get_script() == null or not String((n.get_script() as Script).resource_path).ends_with("star_field.gd") or n.has_meta("b40"):
				continue
			n.set_meta("b40", true)
			var mm := (n as MultiMeshInstance3D).multimesh
			var r := RandomNumberGenerator.new()
			r.seed = 53
			for i in mm.instance_count:
				var x := mm.get_instance_transform(i)
				var p := pow(r.randf(), 3.2)          # çoğu sönük
				mm.set_instance_transform(i, Transform3D(x.basis * Basis.from_scale(Vector3.ONE * lerpf(0.42, 0.90, p)), x.origin))
				var c := mm.get_instance_color(i)
				mm.set_instance_color(i, Color(c.r, c.g, c.b) * lerpf(0.50, 1.0, p))

	## Gök: Haliç ekibinin göğü (`assets/models/g/halic/gok`), bütün oyunun göğü o olacak. Bölümler ProceduralSkyMaterial'ın renklerini okuyup
	## yazdığı için env.sky'a DOKUNULMAZ; aynı gölgelendirici, uzak düzleme çizilen bir perde olur. Saat, göğün renklerinden bulunur; iki saat
	## arasında (şafak sökerken) ikisi karışır. Ortam ışığı renkten geldiği için ışık hesabı değişmez.
	const GOK_YOL := "res://assets/models/g/halic/gok/"
	const GOK_SAAT := {"gece": [Color("0b1330"), Color("2a3560")], "sabah": [Color("5a7ab0"), Color("f0b080")],
		"gunduz": [Color("4a86c8"), Color("c8dcec")], "aksam": [Color("33406e"), Color("e0804a")]}
	static var _gok_kod: Shader
	static var _gok_mal := {}

	func _gok(ust: Color, uf: Color, isik: DirectionalLight3D) -> void:
		if not ResourceLoader.exists(GOK_YOL + "ist_gok.gd"):
			return
		var d := []
		for k: String in GOK_SAAT:
			var a: Color = GOK_SAAT[k][0]
			var b: Color = GOK_SAAT[k][1]
			d.append([Vector3(ust.r - a.r, ust.g - a.g, ust.b - a.b).length() + Vector3(uf.r - b.r, uf.g - b.g, uf.b - b.b).length(), k])
		d.sort()
		var yon := isik.global_basis.z if isik != null else Vector3(0.3, 0.7, -0.5).normalized()
		for i in 2:
			if gokler.size() <= i:
				var q := QuadMesh.new()
				q.size = Vector2(2, 2)
				var n := MeshInstance3D.new()
				n.name = "Gok%d" % i
				n.mesh = q
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
				add_child(n)
				gokler.append(n)
			var g: MeshInstance3D = gokler[i]
			var pay: float = 1.0 - smoothstep(0.42, 0.62, float(d[0][0]))          # fırtına ve duman göğü bölümün kendisinde kalır
			if i == 1:
				pay *= float(d[0][0]) / maxf(float(d[0][0]) + float(d[1][0]), 0.001)
			g.visible = pay > 0.02
			if not g.visible:
				continue
			var m := _gok_malzeme(d[i][1], i)
			m.set_shader_parameter("gunes_yon", yon)
			m.set_shader_parameter("pay", pay)
			g.material_override = m

	static func _gok_malzeme(kip: String, sira: int) -> ShaderMaterial:
		var ad := "%s%d" % [kip, sira]
		if not _gok_mal.has(ad):
			var kay: ShaderMaterial = (load(GOK_YOL + "ist_gok.gd") as GDScript).kur(Environment.new(), kip, null)
			if _gok_kod == null:
				_gok_kod = Shader.new()
				_gok_kod.code = kay.shader.code.replace("shader_type sky;", "shader_type spatial;") \
					.replace("render_mode disable_fog;", "render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;\nglobal uniform vec4 is_t0;\nuniform vec3 gunes_yon = vec3(0.3, 0.7, -0.5);\nuniform float pay = 1.0;\nvarying vec3 bak;") \
					.replace("void sky() {", "void vertex() {\n	vec4 q = INV_PROJECTION_MATRIX * vec4(VERTEX.xy, 0.5, 1.0);\n	bak = mat3(INV_VIEW_MATRIX) * (q.xyz / q.w);\n	POSITION = vec4(VERTEX.xy, CLIP_SPACE_FAR, 1.0);\n}\nvoid fragment() {") \
					.replace("vec3 d = EYEDIR;", "vec3 d = normalize(bak);") \
					.replace("LIGHT0_ENABLED ? LIGHT0_DIRECTION : normalize(vec3(0.3, 0.7, -0.5))", "gunes_yon") \
					.replace("AT_CUBEMAP_PASS", "false") \
					.replace("float o1 = textureLod(tul, uo, lod).g;", "float o1 = mix(textureLod(tul, uo, lod).g, textureLod(tul, uo, lod + 2.6).g, 0.50);") \
					.replace("hava = mix(hava, rs, ince * 0.78);", "hava = mix(hava, rs, ince * mix(0.78, 0.98, min(yildiz, 1.0) * smoothstep(0.05, 0.35, ince)));") \
					.replace("COLOR = cik(hava)", "ALPHA = pay;\n	ALBEDO = cik(hava * is_t0.x)")
			var m := ShaderMaterial.new()
			m.shader = _gok_kod
			for u: Dictionary in kay.shader.get_shader_uniform_list():
				var v: Variant = kay.get_shader_parameter(u["name"])
				if v != null:
					m.set_shader_parameter(u["name"], v)
			m.render_priority = -100 + sira
			if kip == "gunduz":          # mevziden surun ardına bakışta kule kümeler görünsün; tül azalsın, tepe mavisi doysun
				m.set_shader_parameter("yon_kayma", 0.80)
				m.set_shader_parameter("sirus", 0.20)
				m.set_shader_parameter("obek", 0.0)
				for u: String in ["pus", "ufuk"]:          # ufkun ucu karenin en parlak yeriydi, topla yarışıyordu
					m.set_shader_parameter(u, (kay.get_shader_parameter(u) as Vector3) * Vector3(0.68, 0.74, 0.82))
				for u: String in ["tepe", "orta"]:
					m.set_shader_parameter(u, (kay.get_shader_parameter(u) as Vector3) * Vector3(0.80, 0.95, 1.10))
			elif kip == "gece":          # bulut tabanı açık ufuk bandına cetvelle oturuyordu: pus göğün orta tonuna yaklaşır
				m.set_shader_parameter("pus_boy", 10.0)
				m.set_shader_parameter("pus", (kay.get_shader_parameter("pus") as Vector3).lerp(kay.get_shader_parameter("orta") as Vector3, 0.80) * Vector3(1.0, 0.94, 1.06))
			elif kip == "aksam":         # yüksek öbekler yırtık kâğıt gibi kesikti: kenarı yumuşadı (yukarıda), örtüsü biraz seyreldi
				m.set_shader_parameter("obek", 0.62)
			_gok_mal[ad] = m
		return _gok_mal[ad]

	func kis(oran: float) -> void:
		kisik = oran
		for a in _alev:
			a.visible = (_gun < 0.6 or _aksam > 0.5) and kisik > 0.12
			a.scale = Vector3.ONE * lerpf(0.55, 1.0, kisik)
		for l in _isik:
			l.set_meta("base", float(l.get_meta("guc")) * maxf(1.0 - _gun, _aksam * 0.55) * kisik)
			l.light_energy = float(l.get_meta("base"))
		if ates != null and is_instance_valid(ates):
			ates.visible = _gun < 0.3 and _aksam < 0.5
		for m: ShaderMaterial in yerler:
			m.set_shader_parameter("havuz", maxf(1.0 - _gun, _aksam * 0.30) * kisik)

	func mesale(yer: Vector3, liste: Array) -> void:
		var a := Node3D.new()
		a.position = yer + Vector3(0, 2.14, 0)
		add_child(a)
		Flame.add(a, Vector3.ZERO, 0.26, 0.52, 1.1)
		_alev.append(a)
		var l := OmniLight3D.new()
		l.position = yer + Vector3(0, 2.62, 0)
		l.light_color = Color("ffbc68")
		# topun yanındaki meşale tunç gövdeyi boydan tutar; çit boyundakiler dibindeki kişiyi yakmasın
		l.omni_range = 13.0 if absf(yer.x) < 6.0 and yer.z < 11.0 else (15.0 if yer.x > 8.0 else 9.5)      # sağ sepet duvarının ucu ve geniş köşesi kapkara kalıyordu
		# havuz: dibi sıcak ve parlak, on adımda sönen halka; araları ay ışığının soğuk mavisinde kalır
		l.omni_attenuation = 1.0 if yer.z > 11.0 else (1.5 if yer.x > 8.0 else 2.1)
		l.set_meta("guc", 8.0 if absf(yer.x) < 6.0 and yer.z < 11.0 else (0.55 if yer.z > 11.0 else (8.5 if yer.x > 8.0 else 6.0)))
		l.set_meta("base", 0.0)
		l.light_energy = 0.0
		add_child(l)
		_isik.append(l)
		liste.append(l)
		_imza = 0
