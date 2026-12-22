extends RefCounted
## G35 AĞIZ YAMASI sürücüsü: tools/agiz35/yama.py'nin Blender'da modellediği ağız (GLB'de ayrı düğüm "Agiz35": dudaklar,
## dişler, dil, ağız boşluğu, bıyık). Ağız şekilleri karışım şeklidir (blend shape, g_deri_yuz_yama_veri.gd SIRA); çenenin
## inişi Jaw kemiğinden gelir. Malzeme: yamanın kendi dokusu, yüzün toon ışığıyla aynı ayar; ağız içi ve diş aydınlığı
## şekle göre (IC / DIS). Yamalı modelde eski uzak-ağız gölgelendiricisi (g_deri_yuz.gd uzak_malz) kullanılmaz.

const Veri := preload("res://scripts/npc/g_deri_yuz_yama_veri.gd")
const DUGUM := "Agiz35"
## Şekil sıraları (Veri.SIRA ile aynı; tests/_agiz35/sinama.gd denetler)
enum { M_, F_, A_, E_, I_, O_, U_, S_, SH_, T_, GUL_, UZ_, DUD_ }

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
uniform vec3 uzak_dudak = vec3(1.02, 1.13, 1.16);
uniform float ic_isik = 0.72;
uniform float ic_taban = 0.10;

void fragment() {
	// UV2.x: 2 dudak kırmızısı, 1 deri/bıyık, 0 ağız içi; UV2.y: diş payı
	vec3 c = texture(texture_albedo, UV).rgb * albedo.rgb;
	float ic = 1.0 - clamp(UV2.x, 0.0, 1.0);
	float dis = clamp(UV2.y, 0.0, 1.0);
	// diş gölgede sıcak koyulur (gri-zeytin değil)
	vec3 dg = pow(vec3(clamp(agiz_dis, 0.05, 1.0)), mix(vec3(0.98, 1.06, 1.18), vec3(0.72, 1.24, 1.34), uzak));      // uzakta dudak arası gölgesi kızıl
	c *= mix(vec3(1.0), mix(vec3(agiz_ic), dg, dis), ic);
	// uzakta dudak 2–3 piksel: açıklığı tenin 0,80–0,85'ine çıkar, doygunluğu artmaz; koyu dudak ağız oyuğuyla birleşip leke
	// okunuyordu (G35 ek 2). Yakında hafifçe koyulur.
	c *= mix(vec3(1.0), mix(vec3(0.965, 0.93, 0.927), uzak_dudak, uzak), clamp(UV2.x - 1.0, 0.0, 1.0));
	// uzakta ağız içi tek koyu oyuk okunmasın: dil ve iç yüz aydınlanır (en koyu yer sRGB 45'in altına inmez)
	float dil = step(0.5, UV.x) * (1.0 - dis);
	c *= 1.0 + uzak * ic * (1.0 - dis) * mix(0.45, 0.60, dil);
	c *= 1.0 + uzak * ic * dis * 0.38;
	// uzakta dudağın tenle sınırı okunsun: alt dudağın altında yumuşak gölge, üst dudağın üstünde ince ışık (yalnız ağız
	// bölgesinin deri satırları; atlas düzeni tools/agiz35/boya.py B_AGIZ, satir_v)
	if (UV.x < 0.5) {
		vec2 a = vec2((UV.x * 1024.0 - 6.0) / 500.0, (UV.y * 512.0 - 4.0) / 504.0);
		float orta = abs(sin(6.2831853 * a.x));
		float golge = exp(-pow((a.y - 0.345) / 0.055, 2.0)) * smoothstep(0.25, 0.9, orta) * step(0.5, a.x);
		float isik = exp(-pow((a.y - 0.375) / 0.030, 2.0)) * smoothstep(0.35, 0.9, orta) * step(a.x, 0.5);
		// alt dudağın dolgun yerinde yumuşak ışık (dolgunluk uzaktan okunsun)
		c *= 1.0 + 0.12 * uzak * exp(-pow((a.y - 0.56) / 0.07, 2.0)) * smoothstep(0.45, 0.95, orta) * step(0.5, a.x);
		c *= vec3(1.0) - vec3(0.26, 0.29, 0.30) * golge * uzak + vec3(-0.05, -0.045, -0.04) * isik * uzak;
	}
	// dudağın ağza dönen iç kenarı gölgede kalır (öz gölge yok: ters ışıkta uzak köşede parlak çizgi okunuyordu)
	float kenar = smoothstep(0.10, 0.40, UV2.x) * (1.0 - smoothstep(0.70, 0.98, UV2.x)) * (1.0 - dis);
	c *= vec3(1.0) - vec3(0.30, 0.34, 0.34) * kenar;
	ALBEDO = c * mix(1.0, ic_isik, ic);
	METALLIC = 0.0;
	SPECULAR = specular * smoothstep(0.7, 1.0, UV2.x);
	ROUGHNESS = roughness;
	RIM = rim * (1.0 - ic) * (1.0 - 0.85 * clamp(UV2.x - 1.0, 0.0, 1.0));      // dudak kıvrımında parlak kenar çizgisi olmasın
	RIM_TINT = rim_tint;
	EMISSION = c * (ic_taban * ic) + emission.rgb * c * emission_energy * (1.0 - 0.6 * ic);
}
"""
static var _sh: Shader


static func mi_mi(n: Node) -> bool:
	return n is MeshInstance3D and str(n.name).begins_with(DUGUM)


## Yamanın malzemesi: yüz malzemesinin (toon) ayarları + yamanın kendi dokusu
static func malzeme(bm: BaseMaterial3D) -> ShaderMaterial:
	if _sh == null:
		_sh = Shader.new()
		_sh.code = KOD
	var sm := ShaderMaterial.new()
	sm.shader = _sh
	sm.set_shader_parameter("albedo", bm.albedo_color)
	sm.set_shader_parameter("texture_albedo", bm.albedo_texture)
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
const SURUM := 1


static func dugum(model: Node) -> MeshInstance3D:
	for n in model.find_children(DUGUM + "*", "MeshInstance3D", true, false):
		return n as MeshInstance3D
	return null


static func mi_malz(m: Material) -> bool:
	return m is ShaderMaterial and _sh != null and (m as ShaderMaterial).shader == _sh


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
		var lods: Dictionary = load("res://scripts/npc/g_deri_pisir.gd").lod_dizinleri_kisi(arr)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, bs, lods)
		out.surface_set_material(si, am.surface_get_material(si))
		out.surface_set_name(si, am.surface_get_name(si))
	return out


## ---------------------------------------------------------------------------------------------------------------------
## Ağırlıklar: LipSync.paylar (hangi sesler) × LipSync.poz çenesi (ne kadar açık) → karışım şekli ağırlıkları (Veri.SIRA).
## Genlik a = çene / payların beklediği çene: poz()'un bütün zamanlama kuralları (m/b/p tam kapanış, ünlü tutması, zarf)
## aynen geçerli; çene 0 iken bütün açık şekiller 0, m/b/p'de yalnız bastırılmış dudak (M).
const GENLIK_TAVAN := 1.2
## Kısık ünlüde biçim (yuvarlaklık, genişlik) çeneden biraz geç söner
## Uzak kamerada ünlü biçimi artırımı (GDeriYuz.UZAK_BAS … + UZAK_ARALIK m arasında 0 → bu)
const UZAK_BICIM := 0.25
## o/u'da daha az: şekil 1,25 katında daralıp dikey yarığa döner
const UZAK_YUVARLAK := 0.12
const UZAK_UNSUZ := 0.58
const BICIM_KALIR := 0.25

static func agirlik(p: PackedFloat32Array, cene0: float, ek: Vector2, bic := Vector2(1.0, 0.0), uzak := 0.0) -> PackedFloat32Array:
	var cene := cene0 * bic.x
	var o := PackedFloat32Array()
	o.resize(Veri.SIRA.size())
	var L := LipSync.POZ
	var W := PackedFloat32Array()       # şekil payı
	W.resize(o.size())
	W[F_] = p[LipSync.F]
	W[A_] = p[LipSync.ACIK]
	W[E_] = p[LipSync.GEN_E]
	W[I_] = p[LipSync.GEN_I] + 0.5 * p[LipSync.PAY_Y]
	W[O_] = p[LipSync.YUV_O]
	W[U_] = p[LipSync.YUV_U]
	W[S_] = p[LipSync.DIS]
	W[SH_] = p[LipSync.PAY_SH]
	W[T_] = p[LipSync.ORTA] + 0.5 * p[LipSync.PAY_Y]
	var x := W[F_] * float(L[LipSync.F][0]) + W[A_] * float(L[LipSync.ACIK][0]) + W[E_] * float(L[LipSync.GEN_E][0]) \
		+ W[I_] * float(L[LipSync.GEN_I][0]) + W[O_] * float(L[LipSync.YUV_O][0]) + W[U_] * float(L[LipSync.YUV_U][0]) \
		+ (W[S_] + W[SH_]) * float(L[LipSync.DIS][0]) + W[T_] * float(L[LipSync.ORTA][0])
	if cene > 0.0 and x > 0.001:
		# paylar toplamı 1'den az olabilir (sessizlik, m/b/p karışımı): biçim en çok kendi payı kadar
		var top := 0.0
		for k in W.size():
			top += W[k]
		var a := clampf(cene / x, 0.0, GENLIK_TAVAN / maxf(top, 0.05))
		var ab := lerpf(a, sqrt(a), BICIM_KALIR) if a < 1.0 else a
		for k in W.size():
			o[k] = minf(W[k] * ab, GENLIK_TAVAN)
	# f/v: alt dudak üst dişe tam gelsin
	if ek.x > 0.0 and cene > 0.0:
		var f := maxf(o[F_], ek.x)
		var yer := 1.0 - 0.75 * f
		for k in o.size():
			if k != F_:
				o[k] *= yer
		o[F_] = f
	# yuvarlak ünlüye giden ünsüz: dudak öne gelip daralır (çene payı küçük); m/b/p sırasında değil
	if bic.y > 0.0 and ek.y < 0.2 and cene > 0.0:
		var r := bic.y * 0.80
		for k in o.size():
			if k != O_ and k != U_:
				o[k] *= 1.0 - 0.7 * r
		o[U_] = maxf(o[U_], r * (1.0 - o[O_]))
	# diyalog kamerasında (≈ 2–3 m) ağız 15–30 piksel: ünlü biçimleri hafif abartılır (kapanış aynen), ünsüz aralığı daralır
	if uzak > 0.0:
		for k in [A_, E_, I_, O_, U_]:
			o[k] = minf(o[k] * (1.0 + (UZAK_YUVARLAK if k == O_ or k == U_ else UZAK_BICIM) * uzak), 1.0 + UZAK_BICIM)
		for k in [T_, S_, SH_]:
			o[k] *= 1.0 - UZAK_UNSUZ * uzak
	o[M_] = clampf(ek.y, 0.0, 1.0) * (1.0 - clampf(cene / 0.25, 0.0, 1.0))
	return o


## Açık şekilleri toplam çene payı en çok `tavan` olacak biçimde küçültür (yerinde)
## yuv (bicim().y): yuvarlak ünlü komşuluğunda tavan yuvarlak dudağın küçük deliğinden (0,30) aşağı inmez: "üçün" ç'sinde dudak yuvarlak kalır
static func tavanla(o: PackedFloat32Array, tavan: float, yuv := 0.0) -> void:
	tavan = maxf(tavan, 0.30 * yuv)
	var c := cene_payi(o)
	if c <= tavan:
		return
	for k in range(F_, T_ + 1):
		o[k] *= tavan / c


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
	return o


## Şekillerin toplam çene payı (0..1): × Veri.ACI = Jaw dönmesi
static func cene_payi(o: PackedFloat32Array) -> float:
	var c := 0.0
	for k in o.size():
		c += o[k] * float(Veri.CENE[k])
	return clampf(c, 0.0, 1.25)


## Karışım şekli ağırlıklarını ve ağız içi aydınlığını yazar
static func yaz(mi: MeshInstance3D, o: PackedFloat32Array, uzak := 0.0) -> void:
	var n := mini(mi.get_blend_shape_count(), o.size())
	var ic := 1.0
	var dis := 1.0
	# uzaklık payı: dudak kırmızısı 1,2 m'de 1,0 → 2,5 m'de 1,35 katı (ses şekli değil)
	o[DUD_] = uzak
	for k in n:
		mi.set_blend_shape_value(k, o[k])
		ic += o[k] * (float(Veri.IC[k]) - 1.0)
		dis += o[k] * (float(Veri.DIS[k]) - 1.0)
	# uzakta dar aralıkta dişler dudağın gölgesinde: kapalıya yakın ağız soluk bant değil, koyu bir çizgi okunur
	dis *= 1.0 - 0.70 * uzak * (1.0 - smoothstep(0.10, 0.30, cene_payi(o)))
	var m := mi.get_surface_override_material(0)
	if m is ShaderMaterial:
		(m as ShaderMaterial).set_shader_parameter("uzak", uzak)
		(m as ShaderMaterial).set_shader_parameter("agiz_ic", clampf(ic, 0.4, 1.0))
		(m as ShaderMaterial).set_shader_parameter("agiz_dis", clampf(dis, 0.3, 1.0))
