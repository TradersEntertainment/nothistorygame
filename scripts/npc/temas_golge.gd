extends MultiMeshInstance3D
## G36 AYAK ALTI TEMAS GÖLGESİ: kişinin iki tabanının altında ve gövdesinin altında yumuşak koyuluk. Bütün kişiler TEK çoklu ağdır
## (tek çizim çağrısı, leke başına 2 üçgen).
##
## Leke yalnız ayak gerçekten yerdeyken çizilir: bilekten aşağı ışın (Unclip.floor_hit: basılabilir zemin), leke o ayağın kendi
## zemininin yüksekliğine ve eğimine yapışır (basamakta her ayak kendi basamağında); ayak kalkınca söner. Oturan, ata ya da
## kayığa binen, tırmanan, düşen kişide ayak zeminde değildir: leke yok. Gövde lekesi yalnız iki ayak aynı düzlemdeyse.

## Lambalı yerde (gölge düşüren güneş yok) gövde, en güçlü lambanın ters yönüne yumuşak bir gölge uzatır: tek dörtgen, ayaktan uca
## açılıp solar; önünde duvar ya da basamak varsa kısalır, ucunun altında aynı zemin yoksa çizilmez.
##
## Işığın ters yönünde 3 m'den yakın düz duvar varsa gövdenin yumuşak gölgesi duvara da düşer (dört köşesi aynı düzlemdeyse
## ve orada görünen bir ağ varsa).
##
## Aynı ışın kişinin bastığı zemini de verir: o zeminin ortalama rengi kişiye (is_zem) yazılır, alt yarım küreden seken ışık o
## renkte gelir (çimende hafif yeşil, taşta sıcak gri, halıda kızıl).

const Unclip_ := preload("res://scripts/npc/unclip.gd")
const Esya := preload("res://scripts/npc/temas_esya.gd")
const EN_COK := 224             # leke sayısı (en çok 96 eşya, kalanı yakından uzağa kişiler)
const UZAK := 24.0              # bu uzaklıkta söner
const AYAK := Vector2(0.3, 0.52)     # taban lekesinin eni, boyu (m, kişi ölçeğiyle; ayakkabının dışına ~8 cm taşar)
const AYAK_DAR := Vector2(0.24, 0.40) # basamak ya da döşeme kenarında: boşluğun üstüne taşmaz
const GOVDE := Vector2(1.45, 1.25)
const AYAK_GUC := 0.72
const GOVDE_GUC := 0.62
const DUVAR_GUC := 0.95
const DUVAR_UZAK := 3.0
const YON_GUC := 0.65
const KOD := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
//YUZ_TANIM
void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	// Görünen döşeme, yol taşı, halı çarpışma katısının 1-3 cm üstünde olabilir (17: 1,4 cm) ve lekeyi örtüyordu. Köşe göz ışını
	// boyunca 3 cm yüksekliğe çekilir: ekrandaki yeri aynı kalır, yalnız derinliği öne gelir.
	// Duvardaki gölge de öyle, yalnız 4 cm (önündeki kişinin üstüne çıkmasın)
	bool duvar = abs(MODEL_MATRIX[1].y) < 0.5;
	//YUZ_KOSE
	// Alçak eşyanın (şapka siperi, zil) lekesi bu payla eşyanın üstüne binerdi: temas_esya.gd dik eksenin boyuyla payı küçültür
	float cek = 0.03 / max(MODEL_MATRIX[1].y, 1.0);
	float yuk = CAMERA_POSITION_WORLD.y - (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
	v.xyz *= 1.0 - (duvar ? min(0.04 / max(length(v.xyz), 0.1), 0.1) : clamp(cek / max(yuk, 0.3), cek * 0.1, 0.08));
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	float a;
	if (COLOR.r > 0.75) {
		a = 1.0 - smoothstep(0.0, 1.0, length(UV * 2.0 - 1.0));
		a *= a * (1.6 - 0.6 * a);
	} else if (COLOR.r > 0.25) {                                          // eşya: g, b = altında kalan pay; dibinden dışa söner
		vec2 q = max(abs(UV * 2.0 - 1.0) - COLOR.gb, vec2(0.0)) / max(1.0 - COLOR.gb, vec2(0.01));
		if (COLOR.r > 0.6)                                                 // yuvarlak taban (şapka siperi, küp, tabak)
			q = vec2(max(length(UV * 2.0 - 1.0) - COLOR.g, 0.0) / max(1.0 - COLOR.g, 0.01), 0.0);
		a = max(1.0 - length(q), 0.0);
		a *= a;
	} else {
		float x = abs(UV.x * 2.0 - 1.0), s = mix(0.2, 0.55, UV.y);        // gövde gölgesi: v = 0 ayak, 1 uç
		a = (1.0 - smoothstep(0.55 - s, 0.55 + s * 0.8, x)) * smoothstep(0.0, 0.14, UV.y) * (1.0 - smoothstep(0.25, 1.0, UV.y));
	}
	ALBEDO = vec3(0.012, 0.009, 0.008);
	ALPHA = a * COLOR.a;
	//YUZ_PIKSEL
}
"""
## G43: yukarıdaki 3 cm'lik pay ayakkabının alt 3 cm'sinin de önüne geçiyordu: taban düz bir çizgiyle kararıyor, yere batmış gibi
## okunuyordu. Leke artık arkasındaki yüzeyin lekenin düzleminden yüksekliğine göre söner: döşemede tam güç, payın sonunda sıfır;
## ayakkabıda ve eşyada yerden yukarı yumuşak geçiş kalır, çizgi kalmaz. GDERI_LEKEYUZ0=1: eskisi
const YUZ_TANIM := """uniform sampler2D derinlik : hint_depth_texture, filter_nearest, repeat_disable;
varying flat vec3 dik;       // lekenin düzlemi (göz uzayı): dik, bir noktası, payı; duvarda dik sıfır
varying flat vec3 nokta;
varying flat float pay;
"""
const YUZ_KOSE := """dik = duvar ? vec3(0.0) : normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	nokta = MODELVIEW_MATRIX[3].xyz;
	pay = 0.03 / max(MODEL_MATRIX[1].y, 1.0);"""
# Doku yalnız fragment() içinde okunur (GLES3 derinlik dokusunu işlevlerin içinde tanımıyor)
const YUZ_PIKSEL := """if (dot(dik, dik) > 0.5) {
		vec4 g = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, texture(derinlik, SCREEN_UV).r) * 2.0 - 1.0, 1.0);
		ALPHA *= 1.0 - smoothstep(0.25, 1.0, dot(g.xyz / g.w - nokta, dik) / pay);
	}"""

var _kisi: Array = []           # GDeri düğümleri
var _kisi_id: Array[int] = []   # aynı sırada kimlikleri: silinenin kayıtları da silinir
var _sahne_id := 0
var _z := {}                    # GDeri kimliği → [sol [p, y, n, t], sağ […]]
var _dizi := PackedFloat32Array()
var lambalar: Array = []        # isik.gd verir (gündüz boş)
var _yon := {}                  # GDeri kimliği → [bakılan yer, süre, hedef [yön, boy, güç], şimdiki]
var _duvar := {}                # GDeri kimliği → duvardaki gövde gölgesi (_duvara)
var _yer := {}                  # GDeri kimliği → [son bakılan yer, hedef Vector4, şimdiki Vector4]
var _yer_t := 0.0
## HIZ: kameranın görmediği kişinin lekesi hesaplanmaz (26'da 24 m içindeki doksan kişinin ışınları karede 4,3 ms tutuyordu).
## Atlanan süre kişide birikir: ekrana girdiği karede zemini yeniden aranır, geçişleri bitmiş olur (gölge sonradan açılmaz).
## GDERI_LEKEHEP=1: eskisi
var _ara := {}                  # GDeri kimliği → görünmediği süre
static var _hepsi := OS.has_environment("GDERI_LEKEHEP")
var _katilar := {}              # bu turda sorulan zeminler: basılır mı (Unclip.floor_hit onb)
var esya := Esya.new()
static var _aday := {}          # katı kimliği → [[dünya kutusu, ağ], …]
static var _duvar_ag := {}      # düğüm kimliği → çocuk ağlar
static var _renk := {}          # katı/malzeme/doku kimliği → doğrusal ortalama renk (Vector3)


func _init() -> void:
	name = "Temas"
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	var sh := Shader.new()
	sh.code = KOD if OS.has_environment("GDERI_LEKEYUZ0") else KOD.replace("//YUZ_TANIM", YUZ_TANIM) \
		.replace("//YUZ_KOSE", YUZ_KOSE).replace("//YUZ_PIKSEL", YUZ_PIKSEL)
	var m := ShaderMaterial.new()
	m.shader = sh
	m.render_priority = -1
	q.material = m
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = q
	multimesh.instance_count = EN_COK
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	set_meta("no_audit", true)
	set_meta("birlik_yok", true)
	_dizi.resize(EN_COK * 16)


func ekle(g: Node) -> void:
	if not g in _kisi:
		_kisi.append(g)
		_kisi_id.append(g.get_instance_id())


## Çizimden hemen önce (iskeletler bu karenin pozunu aldıktan sonra)
func guncelle(dt: float) -> void:
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		multimesh.visible_instance_count = 0
		return
	var kp := kam.global_position
	var sc := get_tree().current_scene
	var sid := sc.get_instance_id() if sc else 0
	if sid != _sahne_id or _aday.size() + _duvar_ag.size() + _renk.size() > 6000:      # eski sahnenin (ya da çok uzun gezinin) zeminleri
		if sid != _sahne_id:
			esya.bosalt()
		_sahne_id = sid
		_aday.clear()
		_duvar_ag.clear()
		_renk.clear()
	var l: Array = []
	var yuzler := kam.get_frustum()
	var yaricap := 1.6 if lambalar.is_empty() else 4.6      # lamba gölgesi 3 m ötedeki duvara da düşer
	for i in range(_kisi.size() - 1, -1, -1):
		var g = _kisi[i]
		if not is_instance_valid(g):
			for s: Dictionary in [_z, _yon, _duvar, _yer, _ara]:
				s.erase(_kisi_id[i])
			_kisi.remove_at(i)
			_kisi_id.remove_at(i)
			continue
		if g.model == null or g.skel == null or not is_instance_valid(g.kisi) or not g.skel.is_inside_tree() or not g.skel.is_visible_in_tree():
			continue
		var yr: Vector3 = g.skel.global_position
		var d := kp.distance_to(yr)
		if d >= UZAK:
			continue
		if not _hepsi:
			var disarida := false
			for yz: Plane in yuzler:
				if yz.distance_to(yr) > yaricap:
					disarida = true
					break
			if disarida:
				_ara[_kisi_id[i]] = float(_ara.get(_kisi_id[i], 0.0)) + dt
				continue
		l.append([d, g])
	if l.size() * 5 > EN_COK - Esya.EN:
		l.sort_custom(func(a, b): return a[0] < b[0])
	esya.lambali = not lambalar.is_empty()
	if not esya.duvar_mi.is_valid():
		esya.duvar_mi = _gorunen_duvar
	if esya.guncelle(kp, dt):
		for i in esya.dizi.size():
			_dizi[i] = esya.dizi[i]
	var n: int = esya.sayi
	_yer_t -= dt
	_katilar.clear()
	for e: Array in l:
		if n + 5 > EN_COK:
			break
		var kid: int = (e[1] as Object).get_instance_id()
		var gec: float = _ara.get(kid, 0.0)
		if gec > 0.0:
			_ara.erase(kid)
		n = _bir(e[1], e[0], n, dt + gec)
	multimesh.visible_instance_count = n
	if n > 0:
		multimesh.buffer = _dizi
	_har_gonder()


func _bir(g: Node, d: float, n: int, dt: float) -> int:
	var sk: Skeleton3D = g.skel
	var gx := sk.global_transform
	var id := g.get_instance_id()
	if not _z.has(id):
		_z[id] = [[Vector3.INF, 0.0, Vector3.UP, 9.0, true], [Vector3.INF, 0.0, Vector3.UP, 9.0, true]]
	var z: Array = _z[id]
	var ileri: Vector3 = (g.kisi as Node3D).global_basis.z
	ileri.y = 0.0
	ileri = ileri.normalized() if ileri.length_squared() > 1e-6 else Vector3.BACK
	var sc: float = float(g.olcek) * (g.kisi as Node3D).global_basis.get_scale().y / 1.75
	sc = clampf(sc, 0.45, 1.4)
	var sol := 1.0 - smoothstep(UZAK * 0.65, UZAK, d)
	_zemin_rengi(g, id, dt)
	var yer: Array = []
	var es := 0.03 * clampf(d / 6.0, 1.0, 4.0)      # uzaktaki ayağın zemini daha seyrek aranır (24 m'de 12 cm'de bir; lekenin yeri yine her karede)
	for s in 2:
		var p: Vector3 = gx * sk.get_bone_global_pose(g._b["L_Foot" if s == 0 else "R_Foot"]).origin
		var h: Array = z[s]
		h[3] += dt
		if h[3] > 0.4 or absf(p.x - (h[0] as Vector3).x) + absf(p.z - (h[0] as Vector3).z) > es or absf(p.y - (h[0] as Vector3).y) > 0.1:
			var f: Array = Unclip_.floor_hit(g.kisi, p, 0.25, 0.7, true, _katilar)
			if f.is_empty():
				f = _yedek(g.kisi, p, 0.085 * sc)
			h[0] = p
			h[1] = float(f[0]) if not f.is_empty() else NAN
			h[2] = f[1] if not f.is_empty() else Vector3.UP
			h[3] = 0.0
			h[4] = null      # dört köşesinin zemini yalnız leke çizilecekse aranır (havadaki ayak için boşuna dört ışın atılıyordu)
		if is_nan(h[1]) or (h[2] as Vector3).y < 0.6:
			continue
		var acik: float = p.y - h[1] - 0.085 * sc          # tabanın yerden kalkışı (bilek payı düşülmüş)
		var a := 1.0 - smoothstep(0.03, 0.2, acik)
		if a <= 0.01 or acik < -0.25:
			continue
		if h[4] == null:
			h[4] = _duz(g.kisi, Vector3((h[0] as Vector3).x, h[1], (h[0] as Vector3).z), ileri, (GOVDE if s == 1 else AYAK) * 0.4 * sc)
		yer.append([p, h[1], h[2], a])
		# Taban bileğin önünde uzanır: lekenin ortası 7 cm ileride; ayak kalkarken büyüyüp solar
		var by := 1.0 + (1.0 - a) * 0.5
		n = _yaz(n, Vector3(p.x, h[1], p.z) + ileri * 0.065 * sc, h[2], ileri, (AYAK if h[4] else AYAK_DAR) * sc * by, AYAK_GUC * a * sol)
	if yer.size() == 2 and z[1][4] and absf(yer[0][1] - yer[1][1]) < 0.05 and (yer[0][0] as Vector3).distance_to(yer[1][0]) < 0.9 * sc:
		var o: Vector3 = ((yer[0][0] as Vector3) + (yer[1][0] as Vector3)) * 0.5
		o.y = (yer[0][1] + yer[1][1]) * 0.5
		n = _yaz(n, o + ileri * 0.03, ((yer[0][2] as Vector3) + (yer[1][2] as Vector3)).normalized(), ileri, GOVDE * sc, GOVDE_GUC * minf(yer[0][3], yer[1][3]) * sol)
		if not lambalar.is_empty() or _yon.has(id):
			var y: Array = _yone(g, id, o, sc, dt)
			if y[2] > 0.02:
				n = _yaz(n, o + (y[0] as Vector3) * (y[1] * 0.5 - 0.1), Vector3.UP, y[0], Vector2(0.78 * sc, y[1]), y[2] * minf(yer[0][3], yer[1][3]) * sol, 0.0)
			n = _duvar_yaz(id, n, sol)
	elif yer.size() < 2 and d < UZAK * 0.6 and not lambalar.is_empty() and g._b.has("Head"):      # oturan: yere değil, yalnız arkasındaki duvara
		var bas: Vector3 = gx * sk.get_bone_global_pose(g._b["Head"]).origin
		_yone(g, id, bas - Vector3(0, 1.3 * sc, 0), sc, dt, true)
		n = _duvar_yaz(id, n, sol)
	return n


func _duvar_yaz(id: int, n: int, sol: float) -> int:
	var dv: Array = _duvar.get(id, [])
	if dv.is_empty() or dv[3] <= 0.02 or n >= EN_COK:
		return n
	n = _yaz(n, dv[0], dv[1], Vector3.UP, dv[2], dv[3] * sol, 0.5)
	_dizi[n * 16 - 3] = 0.12
	_dizi[n * 16 - 2] = 0.3
	return n


## Lekenin dört köşesi de aynı zeminde mi (basamak, sur kenarı, rıhtım: leke boşluğun üstüne taşmaz)
static func _duz(k: Node3D, o: Vector3, ileri: Vector3, b: Vector2) -> bool:
	var uz := k.get_world_3d().direct_space_state
	var yan := Vector3(ileri.z, 0.0, -ileri.x)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var a := o + yan * q.x * b.x + ileri * q.y * b.y
		if uz.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3(0, 0.12, 0), a - Vector3(0, 0.08, 0), 1)).is_empty():
			return false
	return true


## Ağı gizli zemin (dokulu dörtgenin altındaki çarpışma kutusu: arşiv, 10a) floor_hit'te basılmaz sayılır; tabanı TAM o yüzeyde
## duran ayak için kabul edilir (4 cm), yoksa leke görünmez bir katının üstünde havada kalırdı
static func _yedek(k: Node3D, p: Vector3, bilek: float) -> Array:
	var h := k.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.1, 0), p + Vector3(0, -bilek - 0.06, 0), 1))
	if h.is_empty() or not h["collider"] is StaticBody3D or (h["normal"] as Vector3).y < 0.9 or absf(p.y - (h["position"] as Vector3).y - bilek) > 0.04 + bilek * 0.6:
		return []
	return [(h["position"] as Vector3).y, h["normal"]]


## Gövde gölgesinin yönü, boyu, gücü: lambaların o noktadaki payıyla ağırlıklı ortalama (karşılıklı iki lamba birbirini siler)
func _yone(g: Node, id: int, o: Vector3, sc: float, dt: float, oturan := false) -> Array:
	if not _yon.has(id):
		_yon[id] = [Vector3.INF, 0.0, [Vector3.FORWARD, 0.5, 0.0], [Vector3.FORWARD, 0.5, 0.0]]
	var y: Array = _yon[id]
	y[1] -= dt
	if y[1] <= 0.0 or (y[0] as Vector3).distance_squared_to(o) > 0.06:
		var ilk: bool = y[0] == Vector3.INF
		y[1] = 0.6
		y[0] = o
		var yon := Vector3.ZERO
		var top := 0.0
		var boy := 0.0
		var bas := 1.7 * sc
		for i in range(lambalar.size() - 1, -1, -1):
			var l = lambalar[i]
			if not is_instance_valid(l):
				lambalar.remove_at(i)
				continue
			if not l.is_inside_tree() or not l.is_visible_in_tree() or l.shadow_enabled:
				continue
			if l.has_meta("ic_kutu"):      # kapalı salonun ışığı: yalnız içerideki kişiye
				if not (l.get_meta("ic_kutu") as AABB).has_point(l.to_local(o)):
					continue
			var v: Vector3 = l.global_position - o - Vector3(0, 0.9 * sc, 0)
			var u := v.length()
			var er: float = l.omni_range if l is OmniLight3D else l.spot_range
			if u >= er or l.get_world_3d() != get_world_3d():
				continue
			var w: float = l.light_energy * (l.light_color as Color).srgb_to_linear().get_luminance() * pow(maxf(1.0 - pow(u / er, 4.0), 0.0), 2.0) \
				* pow(maxf(u, 0.5), -(l.omni_attenuation if l is OmniLight3D else l.spot_attenuation))
			if l is SpotLight3D and (-l.global_basis.z).angle_to(-v) > deg_to_rad(l.spot_angle):
				continue
			var yat := Vector3(v.x, 0, v.z)
			top += w
			yon -= yat / maxf(u, 0.01) * w
			boy += clampf(bas * yat.length() / maxf(v.y + 0.9 * sc - bas, 0.25), 0.3, 1.9 * sc) * w
		var guc := 0.0
		if top > 0.0:
			boy /= top
			guc = YON_GUC * smoothstep(0.08, 0.5, yon.length() / top) * top / (top + 0.12)
			yon = yon.normalized() if yon.length_squared() > 1e-8 else Vector3.FORWARD
			var uz := (g.kisi as Node3D).get_world_3d().direct_space_state
			_duvara(id, uz, o, yon, sc, guc, oturan)
			var d := uz.intersect_ray(PhysicsRayQueryParameters3D.create(o + Vector3(0, 0.12, 0), o + Vector3(0, 0.12, 0) + yon * boy, 1))
			if not d.is_empty():
				boy = maxf(o.distance_to(d["position"]) - 0.12, 0.0)
			var a := o + yon * boy
			var z := uz.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3(0, 0.1, 0), a - Vector3(0, 0.1, 0), 1))
			if boy < 0.3 or z.is_empty() or absf((z["position"] as Vector3).y - o.y) > 0.02:
				guc = 0.0
		elif _duvar.has(id):
			_duvar[id][4] = 0.0      # ışık söndü: duvardaki gölge solar (eski yerinde kalıyordu)
		y[2] = [yon, boy, guc]
		if ilk:
			y[3] = [yon, boy, guc]
		elif (y[3] as Array)[2] < 0.02:
			y[3] = [yon, boy, (y[3] as Array)[2]]
	var hz := minf(dt * 5.0, 1.0)
	if _duvar.has(id):
		var dv: Array = _duvar[id]
		dv[3] = move_toward(dv[3], dv[4], dt * 1.5)
	var sm: Array = y[3]
	var he: Array = y[2]
	sm[0] = (sm[0] as Vector3).slerp(he[0], hz).normalized() if (sm[0] as Vector3).dot(he[0]) > -0.99 else he[0]
	sm[1] = lerpf(sm[1], he[1], hz)
	sm[2] = lerpf(sm[2], he[2], hz)
	return sm


## Gövdenin duvardaki gölgesi: _duvar[kimlik] = [orta, dik, boyut, şimdiki güç, hedef güç]
func _duvara(id: int, uz: PhysicsDirectSpaceState3D, o: Vector3, yon: Vector3, sc: float, guc: float, oturan := false) -> void:
	var a := o + Vector3(0, 1.0 * sc, 0)
	var h := {}
	if guc > 0.03:
		h = uz.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + yon * DUVAR_UZAK, 1))
	var g := 0.0
	if not h.is_empty() and h["collider"] is StaticBody3D and absf((h["normal"] as Vector3).y) < 0.1 and yon.dot(h["normal"]) < -0.35:
		var nr: Vector3 = h["normal"]
		nr.y = 0.0
		nr = nr.normalized()
		var p: Vector3 = h["position"]
		var d := a.distance_to(p)
		var b := Vector2(1.25 + 0.35 * d, 1.45 if oturan else 2.05) * sc
		var yan := Vector3.UP.cross(nr)
		g = DUVAR_GUC * guc / YON_GUC * (1.0 - smoothstep(1.2, DUVAR_UZAK, d))
		var kose := PackedVector3Array([p])
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var k := p + yan * q.x * b.x * 0.4 + Vector3.UP * q.y * b.y * 0.4
			kose.append(k)
			var z := uz.intersect_ray(PhysicsRayQueryParameters3D.create(k + nr * 0.25, k - nr * 0.05, 1))
			if z.is_empty() or absf(((z["position"] as Vector3) - p).dot(nr)) > 0.02:
				g = 0.0
				break
		if g > 0.0 and _gorunen_duvar(h["collider"], kose, nr):
			var e: Array = _duvar.get(id, [])
			# Yeri belirgin değiştiyse sıfırdan açılır (duvarda atlayan gölge olmaz)
			_duvar[id] = [p, nr, b, 0.0 if e.is_empty() or (e[0] as Vector3).distance_to(p) > 0.35 else e[3], g]
			return
	if _duvar.has(id):
		_duvar[id][4] = 0.0


## Çarpılan yerde gerçekten görünen, düz yüzlü bir ağ var mı: oyuncuyu tutan görünmez sınır kutusunda gölge havada kalırdı. Aday ağlar
## katının kardeşleri ve bir üst düzeyi (arşivde duvarın kutusu gizli, görünen dokulu yüz onun yanında durur).
static func _gorunen_duvar(col: Object, kose: PackedVector3Array, nr: Vector3) -> bool:
	var ust := (col as Node).get_parent()
	for kat in 3:
		if ust == null:
			return false
		if ust is MeshInstance3D and _yuz_mu(ust, kose, nr):
			return true
		var id := ust.get_instance_id()
		if not _duvar_ag.has(id):
			var l: Array = []
			for c in ust.get_children():
				if c is MeshInstance3D:
					l.append(c)
			_duvar_ag[id] = l
		for c in _duvar_ag[id]:
			if is_instance_valid(c) and _yuz_mu(c, kose, nr):
				return true
		ust = ust.get_parent()
	return false


## Köşelerin hepsi ağın kutusunun o yöne bakan yüzünde mi (6 cm)
static func _yuz_mu(mi: MeshInstance3D, kose: PackedVector3Array, nr: Vector3) -> bool:
	if mi.mesh == null or not mi.is_inside_tree() or not mi.is_visible_in_tree() or not (mi.mesh is BoxMesh or mi.mesh is QuadMesh or mi.mesh is PlaneMesh or mi.mesh.get_aabb().get_volume() < 60.0):
		return false
	var ters := mi.global_transform.affine_inverse()
	var n := (ters.basis * nr).normalized()
	var a := n.abs().max_axis_index()
	if absf(n[a]) < 0.98:
		return false
	var m := mi.get_active_material(0)
	if m is BaseMaterial3D and (m as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
		return false
	var b := mi.mesh.get_aabb()
	var yuz := b.end[a] if n[a] > 0.0 else b.position[a]
	var olc := mi.global_basis.get_scale()
	for k in kose:
		var q := ters * k
		for i in 3:
			var pay := 0.06 / maxf(olc[i], 1e-4)
			if i == a:
				if absf(q[i] - yuz) > pay:
					return false
			elif q[i] < b.position[i] - pay or q[i] > b.end[i] + pay:
				return false
	return true


func _yaz(i: int, p: Vector3, nr: Vector3, ileri: Vector3, b: Vector2, a: float, tur := 1.0) -> int:
	var x := nr.cross(ileri).normalized() * b.x
	var z := x.cross(nr).normalized() * b.y
	var o := p + nr * 0.004
	var k := i * 16
	_dizi[k] = x.x
	_dizi[k + 1] = nr.x
	_dizi[k + 2] = z.x
	_dizi[k + 3] = o.x
	_dizi[k + 4] = x.y
	_dizi[k + 5] = nr.y
	_dizi[k + 6] = z.y
	_dizi[k + 7] = o.y
	_dizi[k + 8] = x.z
	_dizi[k + 9] = nr.z
	_dizi[k + 10] = z.z
	_dizi[k + 11] = o.z
	_dizi[k + 12] = tur
	_dizi[k + 13] = 1.0
	_dizi[k + 14] = 1.0
	_dizi[k + 15] = a
	return i + 1


# ------------------------------------------------------------------ bastığı yerin rengi

func _zemin_rengi(g: Node, id: int, dt: float) -> void:
	var p: Vector3 = (g.kisi as Node3D).global_position
	if not _yer.has(id):
		_yer[id] = [Vector3.INF, Vector4.ZERO, Vector4.ZERO, Vector3.INF]
	var y: Array = _yer[id]
	if _yer_t <= 0.0 and (y[0] as Vector3).distance_squared_to(p) > 1.0:
		_yer_t = 0.05                    # karede en çok bir zemin aranır
		var ilk: bool = y[0] == Vector3.INF
		y[0] = p
		var r := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.3, 0), p + Vector3(0, -0.8, 0), 1)
		var h := (g.kisi as Node3D).get_world_3d().direct_space_state.intersect_ray(r)
		if not h.is_empty():
			var c := _kati_rengi(h["collider"], h["position"])
			var par := c.x * 0.2126 + c.y * 0.7152 + c.z * 0.0722
			if par > 0.002:
				# Açık zemin çok, koyu zemin az sektirir (0,2 doğrusal: kuru toprak = 1)
				var k := clampf(sqrt(par / 0.2), 0.6, 1.45)
				# Seken ışık tek yüzeyden değil çevreden de gelir: doygunluğun %40'ı geçer (çimde duran yemyeşil olmaz)
				var s := Vector3(1.1, 0.98, 0.85).lerp(c / par, 0.4)
				y[1] = Vector4(s.x, s.y, s.z, k)
				if ilk:
					y[2] = y[1]
	var yeni := false
	if (y[2] as Vector4).distance_squared_to(y[1]) > 0.0004:
		y[2] = y[1] if (y[2] as Vector4).w == 0.0 else (y[2] as Vector4).lerp(y[1], minf(dt * 3.0, 1.0))
		yeni = true
	if (y[2] as Vector4).w > 0.0 and (yeni or (y[3] as Vector3).distance_squared_to(p) > 0.09):
		y[3] = p
		_yaz_zemin(p, y[2])


## Zemin rengi haritası: 32×32 kare, kare başına 1,5 m, dünya xz'sinde sarmal (48 m'de bir döner). Kişi bastığı yere yazar,
## gölgelendirici köşede kendi yerinden okur. Kişi başına `instance uniform` OLMAZ: motor onu tanımlayan her ağa yer ayırır,
## sınır ~256 ağ (gl_compatibility); 43o ve 18b'de doluyor, hayvanların ve kumaşın değişkenleri yer bulamıyordu.
const HAR := 32
const KARE := 1.5
var _har := Image.create_empty(HAR, HAR, false, Image.FORMAT_RGBAH)
var _har_t: ImageTexture
var _har_yeni := false

func _yaz_zemin(p: Vector3, v: Vector4) -> void:
	# Konumun çevresindeki 2×2 kare: kare sınırında ayağı oynayan kişi boş kareye düşmez
	var i := floori(p.x / KARE - 0.5)
	var j := floori(p.z / KARE - 0.5)
	var c := Color(v.x, v.y, v.z, v.w)
	for q in 4:
		_har.set_pixel(posmod(i + (q & 1), HAR), posmod(j + (q >> 1), HAR), c)
	_har_yeni = true


func _har_gonder() -> void:
	if not _har_yeni:
		return
	_har_yeni = false
	if _har_t == null:
		_har_t = ImageTexture.create_from_image(_har)
		RenderingServer.global_shader_parameter_set("is_zemin", _har_t.get_rid())
	else:
		_har_t.update(_har)


## Katının görünen ağının ortalama rengi (doğrusal; bulunamazsa sıfır). Bir kez hesaplanır.
static func _kati_rengi(col: Object, p: Vector3) -> Vector3:
	if not col is Node3D:
		return Vector3.ZERO
	var id := col.get_instance_id()
	if not _aday.has(id):
		# Bir katının üstünde çim, yol taşı, halı yan yana durabilir: aday ağlar bir kez toplanır, basılan yerde seçilir
		var l: Array = []
		var par := (col as Node).get_parent()
		if par is MeshInstance3D:
			l.append([AABB(), par])
		elif par != null:
			for c in par.get_children():
				if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
					l.append([(c as MeshInstance3D).global_transform * (c as MeshInstance3D).get_aabb(), c])
		_aday[id] = l
	var secilen: MeshInstance3D = null
	var en := INF
	for e: Array in _aday[id]:
		if not is_instance_valid(e[1]) or not (e[1] as MeshInstance3D).visible:
			continue
		var b: AABB = e[0]
		if b.size == Vector3.ZERO:
			secilen = e[1]
			break
		if p.x > b.position.x and p.x < b.end.x and p.z > b.position.z and p.z < b.end.z and p.y > b.position.y - 0.1 and p.y < b.end.y + 0.1:
			# Üst yüzü tam ayak hizasında olan (döşeme, halı), yalnız kutusu ayağı içine alandan (duvar, çatı) önce gelir
			var a := b.size.x * b.size.z * (1.0 if absf(b.end.y - p.y) < 0.06 else 1e6)
			if a < en:
				en = a
				secilen = e[1]
	if secilen == null:
		return Vector3.ZERO
	var mid := secilen.get_instance_id()
	if not _renk.has(mid):
		_renk[mid] = _malz_rengi(secilen)
	return _renk[mid]


static func _malz_rengi(mi: MeshInstance3D) -> Vector3:
	if mi.mesh == null or mi.mesh.get_surface_count() == 0:
		return Vector3.ZERO
	var m := mi.get_active_material(0)
	var r := Vector3.ZERO
	var kose := false
	if m is BaseMaterial3D:
		var bm := m as BaseMaterial3D
		r = _dog(bm.albedo_color)
		if bm.albedo_texture != null:
			r *= _doku_rengi(bm.albedo_texture)
		kose = bm.vertex_color_use_as_albedo
	elif m is ShaderMaterial:
		var ip = (m as ShaderMaterial).get_shader_parameter("ipucu")      # ortak zemin (zemin.gd): ipucu ya da köşe rengi
		if ip is Color:
			return _dog(ip)
		r = Vector3.ONE
		kose = true
	if kose and mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR:
		var c = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if c is PackedColorArray and not (c as PackedColorArray).is_empty():
			var t := Vector3.ZERO
			var ad := maxi(1, (c as PackedColorArray).size() / 97)
			var n := 0
			for i in range(0, (c as PackedColorArray).size(), ad):
				t += _dog(c[i])
				n += 1
			r *= t / n
	elif m is ShaderMaterial:
		return Vector3.ZERO
	return r


static func _dog(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)


static func _doku_rengi(t: Texture2D) -> Vector3:
	var id := t.get_instance_id()
	if _renk.has(id):
		return _renk[id]
	var r := Vector3.ONE
	var im := t.get_image()
	if im != null and not im.is_empty():
		if im.has_mipmaps() and im.get_mipmap_count() > 3:
			# Yalnız 4×4'lük kademe açılır: 2K dokuyu çözmek takılma yapardı
			var k := im.get_mipmap_count() - 2
			var w := maxi(im.get_width() >> k, 1)
			var hh := maxi(im.get_height() >> k, 1)
			var bas := im.get_mipmap_offset(k)
			var son := im.get_mipmap_offset(k + 1)
			im = Image.create_from_data(w, hh, false, im.get_format(), im.get_data().slice(bas, son))
		if im.is_compressed():
			im.decompress()
		if not im.is_compressed():
			var s := Vector3.ZERO
			for y in im.get_height():
				for x in im.get_width():
					s += _dog(im.get_pixel(x, y))
			r = s / (im.get_width() * im.get_height())
	_renk[id] = r
	return r
