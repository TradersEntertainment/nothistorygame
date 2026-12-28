extends RefCounted
## G35 AĞIZ YAMASI sürücüsü: tools/agiz35/yama.py'nin Blender'da modellediği ağız (GLB'de ayrı düğüm "Agiz35": dudaklar,
## dişler, dil, ağız boşluğu, kabartma bıyık). Ağız şekilleri karışım şeklidir (blend shape, g_deri_yuz_yama_veri.gd SIRA); çenenin
## inişi Jaw kemiğinden gelir. Malzeme: yamanın kendi dokusu, yüzün toon ışığıyla aynı ayar; ağız içi ve diş aydınlığı
## şekle göre (IC / DIS). Yamalı modelde eski uzak-ağız gölgelendiricisi (g_deri_yuz.gd uzak_malz) kullanılmaz.

const Bekle := preload("res://scripts/veri/bekle.gd")

const Isik := preload("res://scripts/npc/kisi_isik.gd")
const Veri := preload("res://scripts/npc/g_deri_yuz_yama_veri.gd")
const DUGUM := "Agiz35"
## Şekil sıraları (Veri.SIRA ile aynı; tests/_agiz35/sinama.gd denetler)
## Dudağın tonu (doğrusal çarpan). Fatih: sıcak çadır ışığında alt dudak yanaktan çok kırmızı kalıyor, dışarı çıkmış dil gibi okunuyordu
const DUDAK_TON := {"fatih": Vector3(0.80, 0.95, 0.90)}
enum { M_, F_, A_, E_, I_, O_, U_, S_, SH_, T_, GUL_, UZ_, DUD_, YK_ }

const KOD := """shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_toon, specular_toon, shadows_disabled;
uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D texture_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float specular = 0.2;
uniform float roughness = 0.9;
uniform float rim = 0.12;
uniform float rim_tint = 0.5;
uniform vec4 emission : source_color = vec4(1.0);
uniform float emission_energy = 0.0;
uniform float agiz_ic = 1.0;
uniform float agiz_dis = 1.0;
uniform float uzak = 0.0;
uniform float gunduz = 0.0;
uniform vec3 uzak_dudak = vec3(0.95, 0.83, 0.81);
uniform float ic_isik = 0.72;
uniform vec3 dudak_ton = vec3(1.0);      // kişiye özel dudak tonu (DUDAK_TON)
#ifdef IS_PI
// G36 ışığı (scripts/level/isik.gd bu kodu yeniden yazar): diş ve dil de ten gibi aydınlanır (gölge dolgusu, ışığın yumuşak
// yayılması, ıslak parıltı); kumaş sayılınca gök ışığında gri-mavi kalıyordu. Koyu boşluk ten sayılmaz: gölge dolgusu
// koyu renge çok verir, boğaz süt rengi oluyordu
float yama_ten(vec3 c, bool k) { return is_tenmi(c, k); }
#define is_tenmi(a, b) max(yama_ten(a, b) * (1.0 - ic), ic * smoothstep(0.30, 0.52, dot(a, vec3(0.30, 0.59, 0.11))))
// Güneşin gölge haritası ağzın içine basamaklı, sert bir kenarla düşüyor, dişi ve boşluğu ikiye bölüyordu (sağda siyah leke).
// Ağız içi zaten dudağın gölgesindedir: güneşin payı azalır, eksileni ortam ışığı verir (YAMA_IC_KAT)
varying float yama_ic;
vec4 yama_gun(float k) { return vec4(is_gun.rgb * k, is_gun.w); }
#define is_gun yama_gun(1.0 - (0.68 + 0.24 * clamp(gunduz - 1.0, 0.0, 1.0)) * yama_ic)
uniform float ic_kat = 1.0;
#define YAMA_IC_KAT ic_kat
#else
#define YAMA_IC_KAT 1.0
#endif

void fragment() {
	// UV2.x: 2 dudak kırmızısı, 1 deri/bıyık, 0 ağız içi; UV2.y: diş payı
	vec3 c = texture(texture_albedo, UV).rgb * albedo.rgb;
	float gun = min(gunduz, 1.0);
	float gunes = uzak * max(gunduz - 1.0, 0.0);      // açık hava güneşi: ten beyaza yanar, ağız açıklığı ancak daha koyu içle okunur
	float ic = 1.0 - clamp(UV2.x, 0.0, 1.0);
	float dis = clamp(UV2.y, 0.0, 1.0);
	// diş gölgede sıcak koyulur (gri-zeytin değil)
	vec3 dg = pow(vec3(clamp(agiz_dis, 0.05, 1.0)), mix(vec3(0.62, 0.68, 0.76), vec3(1.05, 1.20, 1.25), uzak));      // uzakta dudak arası, dudaktan belirgin koyu bir çizgi (dudakla aynı kızıllıkta silikti)
	c *= mix(vec3(1.0), mix(vec3(agiz_ic), dg, dis), ic);
	// uzakta dudak 2–3 piksel: açıklığı tenin 0,80–0,85'ine çıkar, doygunluğu artmaz; koyu dudak ağız oyuğuyla birleşip leke
	// okunuyordu (G35 ek 2). Tenden rengiyle ayrılır (parlak ışıkta da). Yakında hafifçe koyulur.
	c *= mix(vec3(1.0), mix(vec3(0.965, 0.93, 0.927), uzak_dudak * mix(vec3(1.0), vec3(0.88, 0.80, 0.81), gun), uzak) * dudak_ton, clamp(UV2.x - 1.0, 0.0, 1.0));
	// uzakta ağız içi, loş sahnede tek koyu oyuk okunmasın: dil ve iç yüz aydınlanır (en koyu yer sRGB 45'in altına inmez).
	// Parlak sahnede (gunduz) ton eğrisi içi zaten açar, aydınlatılınca soluk pembe kalıyordu: orada tersine hafif koyulur
	float dil = step(0.64, UV.x) * (1.0 - dis);
	c *= 1.0 + uzak * ic * (1.0 - dis) * mix(mix(0.36, 0.62, dil), mix(-0.36, -0.04, dil), gun);
	c *= 1.0 - gunes * (0.26 * ic * (1.0 - dis) + 0.10 * clamp(UV2.x - 1.0, 0.0, 1.0));
	// uzakta dil ve iç yüz doygun kırmızı leke okunmasın
	c = mix(c, vec3(dot(c, vec3(0.30, 0.59, 0.11))) * vec3(1.16, 0.95, 0.88), 0.30 * ic * (1.0 - dis) * mix(0.8, 1.0, uzak));
	// uzakta diş bandı, alt dudaktan belirgin açık ve sarısız okunur (en çok yanağın aydınlığı: tests/_agiz35/parlak.py)
	c *= vec3(1.0) + uzak * ic * dis * mix(vec3(0.24, 0.27, 0.31), vec3(0.06, 0.09, 0.13), gun);      // parlak sahnede ten zaten açık: bant düz beyaz şerit okunuyordu
	// güneş altında ağız içi yalnız mavi gökle aydınlanınca diş, sarı tenin yanında eflatun-gri bir çizgi kalıyordu
	c *= mix(vec3(1.0), vec3(1.36, 1.14, 0.96), max(gunduz - 1.0, 0.0) * ic * (1.0 - uzak * (1.0 - dis)));
	c *= vec3(1.0) + max(gunduz - 1.0, 0.0) * ic * dis * mix(vec3(0.22, 0.14, 0.0), vec3(0.72, 0.86, 0.66), uzak);
	// uzakta dudağın tenle sınırı okunsun: alt dudağın altında yumuşak gölge, üst dudağın üstünde ince ışık (yalnız ağız
	// bölgesinin deri satırları; atlas düzeni tools/agiz35/boya.py B_AGIZ, satir_v)
	if (UV.x < 0.64) {
		vec2 a = vec2((UV.x * 1024.0 - 6.0) / 640.0, (UV.y * 512.0 - 4.0) / 504.0);
		float orta = abs(sin(6.2831853 * a.x));
		// bant uzakta bir pikselden dar kalınca kesik kesik nokta dizisi oluyordu: en az piksel kadar geniş, o oranda zayıf
		float pks = 1.3 * fwidth(a.y);
		float ge = max(0.055, pks);
		float ie = max(0.030, pks);
		float golge = exp(-pow((a.y - 0.345) / ge, 2.0)) * smoothstep(0.25, 0.9, orta) * step(0.5, a.x) * 0.055 / ge;
		float isik = exp(-pow((a.y - 0.375) / ie, 2.0)) * smoothstep(0.35, 0.9, orta) * step(a.x, 0.5) * 0.030 / ie;
		// alt dudağın dolgun yerinde yumuşak ışık (dolgunluk uzaktan okunsun)
		c *= 1.0 + 0.20 * uzak * exp(-pow((a.y - 0.56) / 0.07, 2.0)) * smoothstep(0.45, 0.95, orta) * step(0.5, a.x);
		c *= vec3(1.0) - vec3(0.26, 0.29, 0.30) * golge * uzak + vec3(-0.05, -0.045, -0.04) * isik * uzak;
	}
	// yakında diş, yanağın aydınlığına yakın kırık beyaz (yeni ışıkta sarı-haki kalıyordu)
	c *= mix(vec3(1.0), vec3(0.985, 1.015, 1.06), ic * dis * (1.0 - uzak));
	ALBEDO = c * mix(1.0, mix(ic_isik, 0.87, dis) * YAMA_IC_KAT, ic);
#ifdef IS_PI
	yama_ic = ic;
#endif
	METALLIC = 0.0;
	SPECULAR = specular * smoothstep(0.7, 1.0, UV2.x);
	ROUGHNESS = roughness;
	RIM = rim * (1.0 - ic) * (1.0 - 0.85 * clamp(UV2.x - 1.0, 0.0, 1.0));      // dudak kıvrımında parlak kenar çizgisi olmasın
	RIM_TINT = rim_tint;
	// ağız içi kendinden parlamaz: yalnız sahnenin ışığı (normali yama.py IC_ON ile yüzün önüne yakın → yanakla aynı ışık)
	EMISSION = emission.rgb * c * emission_energy * (1.0 - ic);
}
"""
static var _sh: Shader


static func mi_mi(n: Node) -> bool:
	return n is MeshInstance3D and str(n.name).begins_with(DUGUM)


## Yamanın malzemesi: yüz malzemesinin (toon) ayarları + yamanın kendi dokusu
static func malzeme(bm: BaseMaterial3D) -> ShaderMaterial:
	if _sh == null:
		_sh = Shader.new()
		_sh.code = Isik.kod(KOD)
	var sm := ShaderMaterial.new()
	sm.shader = _sh
	sm.set_shader_parameter("albedo", bm.albedo_color)
	sm.set_shader_parameter("texture_albedo", bm.albedo_texture)
	var kim := bm.albedo_texture.resource_path.get_file().split("_agiz35")[0] if bm.albedo_texture != null else ""
	if DUDAK_TON.has(kim):
		sm.set_shader_parameter("dudak_ton", DUDAK_TON[kim])
	sm.set_shader_parameter("specular", bm.metallic_specular)
	sm.set_shader_parameter("roughness", bm.roughness)
	sm.set_shader_parameter("rim", bm.rim if bm.rim_enabled else 0.0)
	sm.set_shader_parameter("rim_tint", bm.rim_tint)
	if bm.emission_enabled:
		sm.set_shader_parameter("emission", bm.emission)
		sm.set_shader_parameter("emission_energy", bm.emission_energy_multiplier)
	return sm


## ---------------------------------------------------------------------------------------------------------------------
## Ağ: GDeri._etek_kur'un eşi (baş ölçeği + LOD), karışım şekilleriyle. Yama yalnız baş alt ağacına (ve boyuna) bağlıdır:
## etek, en, el, astar adımları ilgilendirmez. SURUM: disk önbelleğinin anahtarına girer (ag kuralı değişince artır).
const SURUM := 4
## LOD eşiği kapalı ağızla ölçülür, oysa ağız açılınca aynı üçgenler gerilir: basamaklar bu kat uzaktan başlar. 1 iken 2–3,5 m'de
## 5.100 üçgen 850'ye iniyordu (halkada koyu benek, köşeli diş ve dudak; tests/_agiz35/lod.gd)
const LOD_KAT := 9.0


static func dugum(model: Node) -> MeshInstance3D:
	for n in model.find_children(DUGUM + "*", "MeshInstance3D", true, false):
		return n as MeshInstance3D
	return null


static func mi_malz(m: Material) -> bool:
	return m is ShaderMaterial and _sh != null and (m as ShaderMaterial).shader == _sh


## Eski dudak kemikleri yamada hiç oynamaz (g_deri_yuz.gd YAMA_KEMIK: Head'e göre dinlenmede, DudakAlt çeneyle birlikte döner):
## kenar köşelerinde kalan payları Head'e / Jaw'a verilir, duruş birebir aynı kalır. Kişi ışığı (kisi_ao.gd TEN_KEMIK) bu
## kemikleri ten saymıyor; Fatih, Giustiniani ve Rıza'nın burun altında ve ağız köşesinde basamaklı koyu lekeler oluyordu
static func _kemik_sadelestir(bo: PackedInt32Array, bone_of: Array, skel: Skeleton3D) -> PackedInt32Array:
	var bas := bone_of.find(skel.find_bone("Head"))
	var cene := bone_of.find(skel.find_bone("Jaw"))
	if bas < 0 or cene < 0:
		return bo
	var es := {}
	for ad: String in ["DudakUst", "Agiz_R", "Agiz_L", "DudakAlt"]:
		var b := bone_of.find(skel.find_bone(ad))
		if b >= 0:
			es[b] = cene if ad == "DudakAlt" else bas
	for i in bo.size():
		bo[i] = es.get(bo[i], bo[i])
	return bo


## Kendi gölgesinin (kisi_ao.gd) disk anahtarına eklenir: ağ kuralı (SURUM) değişince eski pişmiş veri kullanılmasın. Modelin izi
## anahtara GDeri._malzeme'de girer (dosyanın kendi özeti: her modelde, her yeni üretimde kendiliğinden değişir)
static func ao_ek(mi: Node) -> String:
	return "_y%d" % SURUM if mi_mi(mi) else ""


const KisiAo := preload("res://scripts/npc/kisi_ao.gd")
const AO_YAY := 0.0085                      # halkadaki farkın yamanın içine dağıldığı uzaklık (model birimi, ≈ 15 mm)
static var _ao_es := {}                     # eşlenmiş örtme anahtarları

## Kendi gölgesi yamada ve gövdede ayrı ayrı pişer: kesim halkasında aynı yerdeki iki köşe farklı örtme alıyor, yanakta yamanın
## köşeli kenarı seçiliyordu (Şehzade). İkisi de hazır olunca yamanın halka köşeleri gövdenin değerini alır, fark içeriye yumuşakça söner.
## Kişi ışığı eski dudak kemiklerini ten saymaz: kesimin hemen dışındaki gövde köşelerinde ten izni 0, bitişiğinde 255 idi (yanakta
## köşeli basamak). Bu kemikler yüzdedir: gövdenin ten izni burada düzeltilir.
## HIZ: ağların köşeleri karede bir yüzeyden okunur, bütün hesap iş parçacığında (kişinin ilk göründüğü karede 55-70 ms sürüyordu).
## Dönüş: iş bitti (gölge ya da köşeler bekleniyorsa false: çağıran sonraki karede yine sorar)
static var _ao_hz := {}                     # hazırlığı süren yamanın kimliği → {yuz: [[köşe, kemik, ağırlık, dosya, doku, dudak, ten, ad]…], …}

static func ao_esle(mi: MeshInstance3D) -> bool:
	var m := mi.get_surface_override_material(0)
	if m == null:
		return true
	var k: String = m.get_meta("kisi_ao", "")
	var hk := mi.get_instance_id()
	if k == "" or _ao_es.has(k):
		_ao_hz.erase(hk)
		return true
	var d := KisiAo.doku(m) as ImageTexture
	if d == null or mi.get_parent() == null:
		return false
	var l: Array = []                       # [düğüm, yüzey, malzeme]
	for q in mi.get_parent().get_children():
		var g := q as MeshInstance3D
		if g == null or g == mi or not (g.mesh is ArrayMesh) or g.skin == null:
			continue
		for i in g.mesh.get_surface_count():
			var bm := g.get_active_material(i)
			if bm == null or not bm.has_meta("kisi_ao"):
				continue
			if KisiAo.doku(bm) == null:
				return false                # gövde daha pişmedi: sonraki karede
			l.append([g, i, bm])
	# Hazırlık yarımken kişinin giysisi ya da yaması değişirse baştan
	var iz := [mi.mesh.get_rid()]
	for e: Array in l:
		iz.append_array([(e[0] as MeshInstance3D).mesh.get_rid(), e[1], str((e[2] as Material).get_meta("kisi_ao"))])
	var v: Dictionary = _ao_hz.get(hk, {})
	if v.is_empty() or v["iz"] != iz:
		v = {"k": k, "d": d, "iz": iz, "yuz": [], "dosya": KisiAo.DIZIN.path_join(k + ".bin")}
		if _ao_hz.size() > 24:              # yarıda silinen kişilerden kalanlar
			_ao_hz.clear()
		_ao_hz[hk] = v
		var dz := mi.mesh.surface_get_arrays(0)
		v["yv"] = dz[Mesh.ARRAY_VERTEX]
		v["uv2"] = dz[Mesh.ARRAY_TEX_UV2]
		return false
	var n := (v["yuz"] as Array).size()
	if n < l.size():
		(v["yuz"] as Array).append(_ao_yuzey(l[n][0], l[n][1], l[n][2]))
		return false
	_ao_hz.erase(hk)
	_ao_es[k] = true
	v["is"] = WorkerThreadPool.add_task(_ao_hesap.bind(v), false, "agiz_ao")
	return true


## Gövde yüzeyinin köşeleri; dudak kemiği varsa ten izni düzeltmesi için kemikleri de
static func _ao_yuzey(g: MeshInstance3D, si: int, bm: Material) -> Array:
	var dz := g.mesh.surface_get_arrays(si)
	var bo := PackedInt32Array()
	var we := PackedFloat32Array()
	var dudak := {}
	var ten := {}
	if dz[Mesh.ARRAY_BONES] is PackedInt32Array:
		var sk := g.get_node_or_null(g.skeleton) as Skeleton3D
		for b in g.skin.get_bind_count():
			var ba := str(g.skin.get_bind_name(b))
			if ba == "" and sk != null and g.skin.get_bind_bone(b) >= 0:
				ba = sk.get_bone_name(g.skin.get_bind_bone(b))
			ba = ba.to_lower()
			if ba.begins_with("dudak") or ba.begins_with("agiz"):
				dudak[b] = true
				ten[b] = true
			for p in KisiAo.TEN_KEMIK:
				if ba.contains(p):
					ten[b] = true
		if not dudak.is_empty():
			bo = dz[Mesh.ARRAY_BONES]
			we = dz[Mesh.ARRAY_WEIGHTS]
	return [dz[Mesh.ARRAY_VERTEX], bo, we, KisiAo.DIZIN.path_join(str(bm.get_meta("kisi_ao")) + ".bin"), KisiAo.doku(bm), dudak, ten, g.name]


## (iş parçacığında) gövdenin halkadaki örtmesini bul, yamanınkiyle farkını yamanın içine yay
static func _ao_hesap(v: Dictionary) -> void:
	var yv: PackedVector3Array = v["yv"]
	var kutu := AABB(yv[0], Vector3.ZERO)
	for p in yv:
		kutu = kutu.expand(p)
	kutu = kutu.grow(0.002)
	var gov := {}                           # yuvarlanmış yer → [örtme toplamı, ten izni toplamı, sayı]
	var koy: Array = []                     # [doku, baytlar]: ana iş parçacığında yazılır
	for e: Array in v["yuz"]:
		var gv: PackedVector3Array = e[0]
		var gb := FileAccess.get_file_as_bytes(e[3])
		if gb.size() != gv.size() * 2:
			continue
		if not (e[1] as PackedInt32Array).is_empty() and _ten_duzelt(e, gb):
			koy.append([e[4], gb])
		for j in gv.size():
			if kutu.has_point(gv[j]):
				var y := Vector3i((gv[j] * 5000.0).round())
				var o: Vector3 = gov.get(y, Vector3.ZERO)
				gov[y] = o + Vector3(gb[j * 2], gb[j * 2 + 1], 1.0)
	v["koy"] = koy
	var b := FileAccess.get_file_as_bytes(v["dosya"])
	if b.size() == yv.size() * 2 and not gov.is_empty():
		var hp := PackedVector3Array()
		var hf := PackedVector2Array()
		for j in yv.size():
			var y := Vector3i((yv[j] * 5000.0).round())
			if gov.has(y):
				var o: Vector3 = gov[y]
				hp.append(yv[j])
				hf.append(Vector2(o.x / o.z - b[j * 2], o.y / o.z - b[j * 2 + 1]))
		var en_f := 0.0
		for x in hf:
			en_f = maxf(en_f, maxf(absf(x.x), absf(x.y)))
		if en_f >= 4.0:
			koy.append([v["d"], _ao_yay(b, yv, v["uv2"], hp, hf)])
			if OS.has_environment("AGIZ_AO_YAZ"):
				print("AO43 ", v["k"], " halka=", hp.size())
	_ao_koy.bind(v).call_deferred()


static func _ao_yay(b: PackedByteArray, yv: PackedVector3Array, uv2: PackedVector2Array, hp: PackedVector3Array, hf: PackedVector2Array) -> PackedByteArray:
	for j in yv.size():
		if uv2[j].x < 0.5:                  # ağız içi: halkadan uzakta, kendi değeri
			continue
		var en := INF
		var t := Vector2.ZERO
		var w := 0.0
		for h in hp.size():
			var u := yv[j].distance_squared_to(hp[h])
			en = minf(en, u)
			var a := 1.0 / (u * u + 1e-13)
			t += hf[h] * a
			w += a
		var f := 1.0 - smoothstep(0.0, AO_YAY, sqrt(en))
		if f > 0.0:
			t *= f / w
			b[j * 2] = clampi(roundi(b[j * 2] + t.x), 0, 255)
			b[j * 2 + 1] = clampi(roundi(b[j * 2 + 1] + t.y), 0, 255)
	return b


static func _ao_koy(v: Dictionary) -> void:
	Bekle.gorev(v["is"])
	for e: Array in v["koy"]:
		var d: ImageTexture = e[0]
		var b: PackedByteArray = e[1]
		b.resize(KisiAo.EN * d.get_height() * 2)
		d.update(Image.create_from_data(KisiAo.EN, d.get_height(), false, Image.FORMAT_RG8, b))
		if OS.has_environment("AGIZ_AO_YAZ"):
			print("AO43D ", v["k"], " ", hash(b))


## (iş parçacığında) gövdenin ağız çevresinde dudak kemiği payı baş sayılır; gb yerinde düzeltilir. Dönüş: değişen var
static func _ten_duzelt(e: Array, gb: PackedByteArray) -> bool:
	var bo: PackedInt32Array = e[1]
	var we: PackedFloat32Array = e[2]
	var dudak: Dictionary = e[5]
	var ten: Dictionary = e[6]
	var n := gb.size() / 2
	var adim := bo.size() / n
	var say := 0
	for i in n:
		if gb[i * 2 + 1] == 255:
			continue
		var var_mi := false
		var top := 0.0
		for j in adim:
			var w := we[i * adim + j]
			if w > 0.0 and ten.has(bo[i * adim + j]):
				top += w
				var_mi = var_mi or dudak.has(bo[i * adim + j])
		if var_mi:
			var y := roundi(255.0 * smoothstep(0.25, 0.6, top))
			if y > gb[i * 2 + 1]:
				gb[i * 2 + 1] = y
				say += 1
	if OS.has_environment("AGIZ_AO_YAZ"):
		print("AO43T ", e[7], " duzelen=", say)
	return say > 0


## kucult: Callable(v, bo, we, bone_of, m) → v'yi yerinde küçültür (GDeri._kucuk_ag; katsayılar 1 ise çağrılmaz: null)
static func ag(kaynak: Mesh, skin: Skin, skel: Skeleton3D, kucult) -> ArrayMesh:
	var bone_of: Array = []
	var m := Transform3D.IDENTITY
	var m_var := false
	for b in skin.get_bind_count():
		var bi := skin.get_bind_bone(b)
		if bi < 0:
			bi = skel.find_bone(skin.get_bind_name(b))
		bone_of.append(bi)
		if bi >= 0 and not m_var:
			m = skel.get_bone_global_rest(bi) * skin.get_bind_pose(b)
			m_var = true
	var out := ArrayMesh.new()
	var am := kaynak as ArrayMesh
	for i in am.get_blend_shape_count():
		out.add_blend_shape(am.get_blend_shape_name(i))
	out.blend_shape_mode = am.blend_shape_mode
	for si in am.get_surface_count():
		var arr := am.surface_get_arrays(si)
		# başsız koşuda (sahte çizim sunucusu) şekil dizileri okunmaz: kaynak ağ olduğu gibi kalır (ölçek ve LOD görüntü işi)
		if DisplayServer.get_name() == "headless":
			return null
		var bs := am.surface_get_blend_shape_arrays(si)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var v0 := v.duplicate()
		if kucult is Callable:
			kucult.call(v, arr[Mesh.ARRAY_BONES], arr[Mesh.ARRAY_WEIGHTS], bone_of, m)
			arr[Mesh.ARRAY_VERTEX] = v
			# küçültme her köşede p + (merkez − p)·s: aynı (merkez, s) şekil köşelerine de. s, baş kemiğinden:
			var bas := m.affine_inverse() * skel.get_bone_global_rest(skel.find_bone("Head")).origin
			var pay := PackedFloat32Array()
			pay.resize(v.size())
			for k in v.size():
				var d := bas - v0[k]
				pay[k] = (v[k] - v0[k]).dot(d) / maxf(d.length_squared(), 1e-12)
			var fark := am.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
			for b in bs.size():
				var bv: PackedVector3Array = bs[b][Mesh.ARRAY_VERTEX]
				for k in bv.size():
					bv[k] = bv[k] * (1.0 - pay[k]) if fark else bv[k] + (bas - bv[k]) * pay[k]
				bs[b][Mesh.ARRAY_VERTEX] = bv
		arr[Mesh.ARRAY_BONES] = _kemik_sadelestir(arr[Mesh.ARRAY_BONES], bone_of, skel)
		var lods: Dictionary = load("res://scripts/npc/g_deri_pisir.gd").lod_dizinleri_kisi(arr)
		var lk := {}
		for k in lods:
			lk[float(k) * LOD_KAT] = lods[k]
		lods = lk
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, bs, lods)
		out.surface_set_material(si, am.surface_get_material(si))
		out.surface_set_name(si, am.surface_get_name(si))
	return out


## ---------------------------------------------------------------------------------------------------------------------
## Vizemsiz ağız (kıpırtı, sohbet): Vector3(çene, yuvarlak, geniş) → şekiller
static func agirlik_basit(ag3: Vector3) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	o.resize(Veri.SIRA.size())
	var x := clampf(ag3.x, 0.0, 1.0)
	var y := clampf(ag3.y, 0.0, 1.0)
	var z := clampf(ag3.z, 0.0, 1.0) * (1.0 - y)
	var az := 1.0 - smoothstep(0.12, 0.45, x)
	o[T_] = minf(x / 0.28, 1.0) * az * (1.0 - y)
	o[A_] = x * (1.0 - az) * (1.0 - y) * (1.0 - z)
	o[E_] = x * (1.0 - az) * (1.0 - y) * z
	o[O_] = minf(x / 0.6, 1.0) * y
	# Çene kapalıyken büzme ve germe KAPALI dudakla (dinleyenin kıpırtısı, g_deri_yuz._kipirti): O ve E çeneyle çarpıldığından
	# ikisi de görünmüyordu. Germe GUL + UZ: köşeler yana gider, yukarı-aşağı payları birbirini götürür (I şekli dişleri açıyor)
	var kap := (1.0 - smoothstep(0.03, 0.10, x)) * minf((y + z) * 10.0, 1.0)
	o[T_] *= 1.0 - kap
	o[YK_] = (y - o[O_]) * kap
	o[O_] *= 1.0 - kap
	o[GUL_] = 1.5 * z * kap
	o[UZ_] = 1.8 * z * kap
	return o


## Modelin şekil başına çene payı: CENE, modele özel değerlerle (CENE_M; şekil ve ARALIK o değerle modellendi)
static func cene_tablo(ad: String) -> Array:
	var t: Array = Veri.CENE.duplicate()
	var m: Dictionary = Veri.CENE_M.get(ad, {})
	for s: String in m:
		t[Veri.SIRA.find(s)] = float(m[s])
	return t


## Şekillerin toplam çene payı (0..1): × Veri.ACI = Jaw dönmesi. cene: modelin tablosu (cene_tablo)
static func cene_payi(o: PackedFloat32Array, cene: Array = Veri.CENE) -> float:
	var c := 0.0
	for k in o.size():
		c += o[k] * float(cene[k])
	return clampf(c, 0.0, 1.25)


## Sahnenin ortam ışığından gündüz payı (0 loş oda, gece, otağ … 1 gündüz … 2 açık hava güneşi): ortam rengi × gücü. Ölçülen: arşiv 0,34, otağ 0,19,
## kapı önü ve müze 0,43, sur dibi 0,64
const GUNDUZ_BAS := 0.35
const GUNDUZ_SON := 0.42
const GUNES_BAS := 0.50
const GUNES_SON := 0.62


static func ortam(mi: MeshInstance3D) -> float:
	var w := mi.get_world_3d() if mi.is_inside_tree() else null
	var e: Environment = null
	if w:
		e = w.environment if w.environment else w.fallback_environment
	if e == null:
		return 0.0
	return e.ambient_light_color.get_luminance() * e.ambient_light_energy


static func gunduz(x: float) -> float:
	return smoothstep(GUNDUZ_BAS, GUNDUZ_SON, x) + smoothstep(GUNES_BAS, GUNES_SON, x)


## Karışım şekli ağırlıklarını ve ağız içi aydınlığını yazar
static func yaz(mi: MeshInstance3D, o: PackedFloat32Array, uzak := 0.0) -> void:
	var n := mini(mi.get_blend_shape_count(), o.size())
	var ic := 1.0
	var dis := 1.0
	# uzaklık payı: dudak kırmızısı 1,2 m'de 1,0 → 2,5 m'de 1,35 katı (ses şekli değil). Çağıranın dizisine yazılmaz: g_deri_yuz.
	# _yama_adim onu her kare 0'a çekiyor, "değişmediyse yazma" kapısı susan kişide hiç tutmuyordu
	# uzakta büzük ağız küçük koyu bir nokta kalıyordu: dudak halkası biraz daha dolgun okunur
	var dud := uzak * (1.0 + 0.30 * clampf(o[O_] + o[U_] + 0.6 * o[YK_], 0.0, 1.0))
	var ic_m: Dictionary = mi.get_meta("ic_m", {})
	for k in n:
		var a := dud if k == DUD_ else o[k]
		mi.set_blend_shape_value(k, a)
		# aydınlatılmış ağız içi uzaktaki küçük halka içindir; yakında dil, dudak renginde bir tıkaç gibi duruyordu
		var pay := float(ic_m.get(k, Veri.IC[k])) - 1.0
		ic += a * (pay * lerpf(0.0 if k == U_ else 0.30, 1.0, uzak) if pay > 0.0 else pay)
		dis += a * (float(Veri.DIS[k]) - 1.0)
	ic -= 0.24 * (1.0 - uzak) * o[U_]      # yakında u/ü'nün dar halkası gölgede: taban dudak renginde bir tıkaç okunmasın
	# uzakta dar aralıkta dişler dudağın gölgesinde: kapalıya yakın ağız soluk bant değil, koyu bir çizgi okunur
	# (s, ş, ç'de dişler birbirine değer ve görünür: orada kısılmaz, yoksa ağız kahverengi bir çizgi kalıyor)
	dis *= 1.0 - lerpf(0.60, 0.70, uzak) * (1.0 - smoothstep(0.10, 0.30, cene_payi(o) + 0.26 * (o[S_] + o[SH_]) + 0.24 * uzak * o[I_]))
	# uzakta k/r/t/n'nin aralığında diş bandı parlamaz: a, k, s, ı hep aynı dişli gülümseme okunuyordu
	var top := 0.0
	for k in range(F_, T_ + 1):
		top += o[k]
	dis *= 1.0 - 0.64 * uzak * o[T_] / maxf(top, 0.05)
	var m := mi.get_surface_override_material(0)
	if m is ShaderMaterial:
		(m as ShaderMaterial).set_shader_parameter("uzak", uzak)
		var x := ortam(mi)
		(m as ShaderMaterial).set_shader_parameter("gunduz", gunduz(x))
		# loş sahnede (otağ, gece) eksilen güneş payı yoktur: ağız içi ve diş yüzden parlak kalmasın
		(m as ShaderMaterial).set_shader_parameter("ic_kat", lerpf(1.0, 1.30, smoothstep(0.20, 0.34, x)))
		(m as ShaderMaterial).set_shader_parameter("agiz_ic", clampf(ic, 0.4, 2.0))
		(m as ShaderMaterial).set_shader_parameter("agiz_dis", clampf(dis, 0.3, 1.0))
