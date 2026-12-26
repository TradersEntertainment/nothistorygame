extends Node3D
## Yerebatan Sarnıcı, 1453 (Bölüm 44). docs/BOLUM_YEREBATAN.md.
## Gerçek boyda: iç ölçü ~137,8 × 65 m; 12 sıra × 28 = 336 sütun (aralık 4,75 × 5,0 m), sütun tepesi (yastık taşı) 8,8 m,
## tuğla çapraz tonozların tepesi 11,4 m. Su 2,2 m (Gyllius: "sütunlar suda çok derin duruyordu"). Batı −x, kuzey −z.
## Çizim bütçesi: sütun gövdeleri/başlıklar MultiMesh (gerçek + suyun altında ters kopya = sahte yansıma), tonoz ve
## kemerler tek ağ (yansımasıyla iki), duvarlar tek ağ. Işık huzmeleri ışık değil, toplamsal ağ + toz; yakındaki iki
## huzmenin dibinde birer zayıf OmniLight (oyuncuya en yakın olanlar). Su: saydam, dalgacıklı, parlak yüzey.
## 1453'te Medusa başları çamurun ve suyun altındadır (1985–87 temizliğine dek görünmez): ışık tutulunca seçilir.

const Mutfak := preload("res://scripts/level/mutfak.gd")
const SX := 4.75
const SZ := 5.0
const NX := 28
const NZ := 12
const HALF_X := 68.875          # (NX + 1) * SX / 2
const HALF_Z := 32.5            # (NZ + 1) * SZ / 2
const WATER_Y := 2.2
const CAP_Y := 7.75             # gövdenin tepesi (başlığın altı)
const IMPOST_Y := 8.8           # yastık taşının üstü: kemerler buradan kalkar
const VAULT_H := 2.6
const SHAFT_R := 0.34
## Medusa sütunları (kuzeybatı köşe): [sütun i, sütun j, "side" | "inv"]
const MEDUSA := [[1, 1, "side"], [2, 1, "inv"]]
const MEDUSA_Y := 1.36          # başın (yüzün ortası) yüksekliği: bloğun tepesi su yüzünün 4 cm altında
## Tavus gözü ("gözyaşı") sütunu
const HEN_EYE := [4, 3]      # köşeye giden yolun üstünde: çöken gözü geçince önünden süzülünür ([9, 2] artık yolun dışındaydı)
## Uzak sis: sıralar karanlığa değil, sönük mavimsi griye gömülür (138 × 65 m derinliği okunur)
const HAZE := Color("1a252c")
const FOG_DENSITY := 0.03
## Kuyular (tonoz gözü bx, bz): ilk ikisi oyunun kuyuları: Eudokia'nın kuyusu (düşüş), Yakovos'un evinin kuyusu (çıkış;
## gözün kuzey köşelerindeki iki sütun Medusa'lı)
const WELLS := [[22, 8], [2, 2], [17, 4], [12, 9], [6, 3], [26, 3], [9, 11], [14, 2]]

var _t := 0.0
var water: MeshInstance3D
var beams: Array[Dictionary] = []      # {pos: Vector3 (su yüzündeki merkez), mesh, pool, dust, light}
var medusa: Array[Node3D] = []
var hen_eye: MeshInstance3D
var fall_well := Vector3.ZERO           # Eudokia'nın kuyusunun su yüzündeki merkezi
var exit_well := Vector3.ZERO           # Yakovos'un kuyusu (Medusa köşesi)
var _fish_mm: MultiMesh
var _fish: Array[Dictionary] = []
var _beam_lights: Array[OmniLight3D] = []
var _rings: Array[MeshInstance3D] = []
var _ring_i := 0
var damla_boy := 1.0          # tavandan damlayan suyun halkası (sarsıntıda küçülür: taşın uyarı halkasıyla karışmasın)
var ipler: Array[Dictionary] = []      # suya sarkan kovalar: {"well", "rope", "bucket", "tepe"}
var _drip_t := 1.0
var body: StaticBody3D
var focus := Vector3.ZERO               # balıkların ve damlaların toplandığı yer (oyuncu)
var daylight := 1.0                     # kuyu ağızlarının parlaklığı (0: gece)
var _caustic_mats: Array[ShaderMaterial] = []
var _reflected_mats: Array[ShaderMaterial] = []
var _pool_mat: ShaderMaterial
var _dust_mat: StandardMaterial3D
var _env: Environment
var _water_mat: ShaderMaterial
## Kayığın çarptığı ek engeller (çöken kasnak, moloz): {a, b: Vector3 (su düzleminde kapsülün uçları), r: float}
var obstacles: Array[Dictionary] = []
var cellar_light: OmniLight3D
var _mud_floor: MeshInstance3D
var _cellar_glow: Array[MeshInstance3D] = []
var _cellar_door_light: OmniLight3D
var _rope_ladder: MeshInstance3D
const BASAMAK_ARA := 0.4
const MERDIVEN_DIP := WATER_Y + 0.25      # ilk basamak bunun 30 cm üstünde (Ladder ile aynı)
var _exit_shaft_mat: ShaderMaterial
var _kiler_kapi_mat: ShaderMaterial
var _kiler_gunes: SpotLight3D      # kapıdan eğik giren güneş (gölgesiz, dar koni) ve havadaki hüzmesi
var _kiler_huzme: MeshInstance3D
const KILER_GUNES := 5.5
var _gun_son := -1.0


static func col_x(i: int) -> float:
	return -HALF_X + (i + 1) * SX


static func col_z(j: int) -> float:
	return -HALF_Z + (j + 1) * SZ


static func column(i: int, j: int) -> Vector3:
	return Vector3(col_x(i), 0.0, col_z(j))


## Tonoz gözünün (iki sütun sırasının arası) su yüzündeki merkezi
static func bay(bx: int, bz: int) -> Vector3:
	return Vector3(-HALF_X + (bx + 0.5) * SX, WATER_Y, -HALF_Z + (bz + 0.5) * SZ)


## Noktaya en yakın sütun (x, z düzleminde) ve uzaklığı
static func nearest_column(p: Vector3) -> Array:
	var i := clampi(roundi((p.x + HALF_X) / SX) - 1, 0, NX - 1)
	var j := clampi(roundi((p.z + HALF_Z) / SZ) - 1, 0, NZ - 1)
	var c := column(i, j)
	return [c, Vector2(p.x - c.x, p.z - c.z).length()]


func _ready() -> void:
	name = "Cistern"
	fall_well = bay(WELLS[0][0], WELLS[0][1])
	exit_well = bay(WELLS[1][0], WELLS[1][1])
	_build_env()
	_build_columns()
	_build_vaults()
	_build_walls()
	_build_water()
	_build_wells()
	_build_medusa()
	_build_hen_eye()
	_build_fish()
	_build_rings()
	_build_collision()


# ================================================================ ortam

func _build_env() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("020304")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("1a2226")
	e.ambient_light_energy = 0.35
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.15
	# Uzaklaşan derinlik: sıralar uzakta sönük, mavimsi bir sise gömülür (set_light ile gözün alışmasına bağlı)
	e.fog_enabled = true
	e.fog_light_color = Color("05080a")
	e.fog_light_energy = 1.0
	e.fog_density = FOG_DENSITY
	e.fog_sky_affect = 0.0
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.glow_bloom = 0.08
	e.glow_hdr_threshold = 0.9
	we.environment = e
	we.name = "CisternEnv"
	add_child(we)
	_env = e


## Gözün alışması / gün ışığı: ambient ortam ışığı enerjisi; haze 0 (zifiri) … 1 (alışmış göz) … >1 (tonoz yarığından gün)
## uzak sisin rengi ve suyun uzak parıltısı da buna bağlı.
func set_light(ambient: float, haze: float) -> void:
	if _env == null:
		return
	_env.ambient_light_energy = ambient
	_env.fog_light_color = Color("05080a").lerp(HAZE, clampf(haze, 0.0, 1.0)) * maxf(1.0, haze)
	if _water_mat:
		_water_mat.set_shader_parameter("glint", Vector3(0.22, 0.27, 0.3) * clampf(haze, 0.0, 2.0))


# ================================================================ sütunlar

func _marble_shader(reflected: bool) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode %s;
uniform float water_y = %f;
uniform float reflected = %f;
uniform vec4 clear_zone = vec4(0.0, 0.0, 0.0, 0.0);
varying vec3 wp;
varying vec3 lp;
varying vec3 tint;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), u.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), u.x), u.y); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lp = VERTEX;
	tint = INSTANCE_CUSTOM.rgb;
}
void fragment() {
	// Berraklaşan suyun (Medusa köşesi) altında ters kopya görünmesin: orada dip ve taş yüzler seçilir
	if (reflected > 0.5 && clear_zone.w > 0.0) {
		// Berrak bölgenin kenarı yumuşak: içte yok, dışa doğru ekran titreşimiyle (dither) yavaşça geri gelir
		float k = smoothstep(clear_zone.w * 0.55, clear_zone.w * 1.25, length(wp.xz - clear_zone.xz));
		if (k < h(floor(FRAGCOORD.xy))) { discard; }
	}
	float y = reflected > 0.5 ? 2.0 * water_y - wp.y : wp.y;
	float a = atan(lp.x, lp.z) + tint.r * 17.0;
	// Mermer: yumuşak bulut ve ince, soluk damar
	float cloud = n2(vec2(a * 2.0, y * 0.8)) * 0.6 + n2(vec2(a * 5.0 + 3.0, y * 2.1)) * 0.4;
	// Prokonnesos mermeri: gövdeyi eğik saran, kenarı dağılan boz kuşaklar (kapalı halkalı damar ağaç budağı gibi okunuyordu)
	float egik = y * 2.3 + cos(a) * 1.15 + sin(a * 2.0) * 0.35 + tint.g * 9.0;
	float kusak = 0.5 + 0.5 * sin(egik + (cloud - 0.5) * 5.5);
	float vein = kusak * kusak * kusak;
	vec3 base = tint * (0.9 + 0.16 * (cloud - 0.5));
	// Damar yakında okunur (uzak sıralar sakin kalır); ikinci, daha ince damar ağı
	float cd = length(wp - CAMERA_POSITION_WORLD);
	float near_k = 1.0 - smoothstep(4.0, 12.0, cd);
	float vein2 = (1.0 - smoothstep(0.0, 0.10, abs(sin(egik * 2.1 + (cloud - 0.5) * 8.0)))) * smoothstep(0.42, 0.7, n2(vec2(cos(a) * 2.4 + 7.0, y * 1.7)));
	base = mix(base, base * vec3(0.70, 0.72, 0.77), vein * (0.28 + 0.22 * near_k) + vein2 * 0.22 * near_k);
	// Su çizgisi: yosun bandı, üstünde kışın yükselen suyun bıraktığı kireç bantları, dipte koyu
	float wl = water_y;
	float algae = 1.0 - smoothstep(wl + 0.05, wl + 0.55, y);
	base = mix(base, vec3(0.16, 0.22, 0.14), algae * 0.85);
	float lime = smoothstep(wl + 1.6, wl + 1.75, y) * (1.0 - smoothstep(wl + 2.6, wl + 3.4, y));
	lime *= 0.55 + 0.45 * n2(vec2(a * 8.0, y * 0.5));
	base = mix(base, vec3(0.86, 0.85, 0.78), lime * 0.35);
	float drip = smoothstep(0.7, 0.95, n2(vec2(a * 6.0, y * 0.12))) * smoothstep(wl + 3.0, wl + 0.8, y);
	base = mix(base, base * vec3(0.86, 0.84, 0.78), drip * 0.25);
	// Islak bant: suyun hemen üstü koyu ve parlak (sütun suya net girer)
	float wet = 1.0 - smoothstep(wl, wl + 0.2, y);
	base *= 1.0 - 0.6 * wet;
	// Suyun altındaki gövde: bulanık yeşile gömülür, aşağı indikçe kaybolur
	if (reflected < 0.5 && y < wl) {
		base = mix(base * vec3(0.45, 0.55, 0.5), vec3(0.06, 0.11, 0.095), smoothstep(wl, wl - 0.9, y));
	}
	if (reflected > 0.5) {
		base *= vec3(0.62, 0.72, 0.70);
		// Yansıma: temas çizgisinde koyu (ıslak bandın aynası), kameranın dibinde sönük (ekranın altında bej bant olmasın)
		base *= mix(0.45, 1.0, smoothstep(0.05, 0.7, wp.y < water_y ? water_y - wp.y : 0.0));
		base *= mix(0.4, 1.0, smoothstep(3.0, 9.0, cd));
		if (!FRONT_FACING) { NORMAL = -NORMAL; }
	}
	ALBEDO = base;
	ROUGHNESS = 0.55 - 0.3 * algae - 0.2 * wet;
	SPECULAR = 0.35;
}
// Yumuşak doyma: yakın ışık (telefon feneri 1–2 m'de, Yakovos'un meşalesi dibinde) mermeri düz beyaza yakmasın
// (denetim 3, k08/k16). Her ışığın katkısı x / (1 + x / K) ile sıkıştırılır; sönük ışıkta Lambert'le aynıdır.
void light() {
	float ndl = max(dot(NORMAL, LIGHT), 0.0);
	vec3 l = ATTENUATION * LIGHT_COLOR / PI * ndl;
	// Toplam üstünden: birikmiş değer sıkıştırılmış tutulur (tersine çevir, ekle, yeniden sıkıştır), meşale + kandil +
	// fener aynı yüzeyde toplanınca da düz beyaza varmaz
	const float K = 0.8;
	vec3 prev = min(DIFFUSE_LIGHT, vec3(K * 0.995));
	vec3 raw = prev / (vec3(1.0) - prev / K) + l;
	DIFFUSE_LIGHT = raw / (vec3(1.0) + raw / K);
	vec3 hv = normalize(LIGHT + VIEW);
	float sp = pow(max(dot(NORMAL, hv), 0.0), 24.0) * 0.12 * ndl;
	vec3 s = ATTENUATION * LIGHT_COLOR / PI * sp;
	SPECULAR_LIGHT += s / (vec3(1.0) + s / 0.25);
}
""" % ["cull_front" if reflected else "cull_back", WATER_Y, 1.0 if reflected else 0.0]
	var m := ShaderMaterial.new()
	m.shader = sh
	if reflected:
		_reflected_mats.append(m)
	return m


## Gövde: hafif konik, 12 yüzlü; altta kaide halkası, üstte boyun halkası
## submerged: gövde suyun altında dibe kadar iner (bulanık suyun ardında koyulaşarak seçilir: sütun suyun içinden çıkar);
## yansıma kopyası için false (aynada suyun üstüne taşmasın)
func _shaft_mesh(submerged := false) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y0 := WATER_Y - 0.05
	if submerged:
		_lathe(st, [[0.0, SHAFT_R + 0.03], [y0, SHAFT_R + 0.01]], 12)
	var rings := [[y0, SHAFT_R + 0.01], [CAP_Y - 0.35, SHAFT_R - 0.035], [CAP_Y - 0.3, SHAFT_R + 0.025], [CAP_Y - 0.15, SHAFT_R + 0.025], [CAP_Y - 0.1, SHAFT_R - 0.03], [CAP_Y, SHAFT_R - 0.03]]
	_lathe(st, rings, 12)
	st.generate_normals()
	return st.commit()


## Dönel yüzey: [y, r] halkaları arasında n yüzlü şeritler. Ön yüz saat yönündedir: dışa bakar; ic: içi görülen baca.
## Eskiden hepsi içe bakıyordu: sütunun yakın yüzü ayıklanıyor, arka duvarının içi çiziliyordu (su çizgisi ters kavisli,
## arkadaki ip gövdenin önünden çıkıyordu).
func _lathe(st: SurfaceTool, rings: Array, n: int, off := Vector3.ZERO, ic := false) -> void:
	for k in rings.size() - 1:
		var ya: float = rings[k][0]
		var ra: float = rings[k][1]
		var yb: float = rings[k + 1][0]
		var rb: float = rings[k + 1][1]
		for s in n:
			var a0 := TAU * s / n
			var a1 := TAU * (s + 1) / n
			var p00 := off + Vector3(sin(a0) * ra, ya, cos(a0) * ra)
			var p01 := off + Vector3(sin(a1) * ra, ya, cos(a1) * ra)
			var p10 := off + Vector3(sin(a0) * rb, yb, cos(a0) * rb)
			var p11 := off + Vector3(sin(a1) * rb, yb, cos(a1) * rb)
			st.add_vertex(p00)
			st.add_vertex(p01 if ic else p11)
			st.add_vertex(p11 if ic else p01)
			st.add_vertex(p00)
			st.add_vertex(p11 if ic else p10)
			st.add_vertex(p10 if ic else p11)


## Kutu, kemer kuşağı ve yaprak düz yüzlüdür: yumuşatma dışında tutulur (köşede normaller karışınca tuğla yönü ve ışık bozuluyor,
## iki yönde çizilen yüzlerde normal sıfırlanıyordu). Sonunda ortak yumuşak gruba dönülür.
func _box(st: SurfaceTool, c: Vector3, s: Vector3) -> void:
	st.set_smooth_group(-1)
	var h := s * 0.5
	var v := [Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z)]
	for f: Array in [[0, 3, 2, 1], [4, 5, 6, 7], [0, 4, 7, 3], [1, 2, 6, 5], [3, 7, 6, 2], [0, 1, 5, 4]]:
		st.add_vertex(c + v[f[0]])      # ön yüz saat yönünde: dışa bakar (içe bakıyordu: yastık taşlarının içi görünüyordu)
		st.add_vertex(c + v[f[2]])
		st.add_vertex(c + v[f[1]])
		st.add_vertex(c + v[f[0]])
		st.add_vertex(c + v[f[3]])
		st.add_vertex(c + v[f[2]])
	st.set_smooth_group(0)


## Başlık türleri (devşirme: her sütun başka binadan): 0 Korint (yaprak sıralı çan), 1 İon (iki salyangoz), 2 yalın
## (kesik koni; Gyllius: "bir kısmı işlenmemiş"). Hepsinin üstünde ikinci yastık taşı (Gyllius: "ikinci bir abaküs").
func _capital_mesh(kind: int) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		0:
			_lathe(st, [[CAP_Y, 0.32], [CAP_Y + 0.25, 0.36], [CAP_Y + 0.5, 0.44], [CAP_Y + 0.62, 0.5]], 12)
			# İki sıra akantus yaprağı: dışa kıvrık uçlar
			for row in 2:
				for k in 8:
					var a := TAU * (k + 0.5 * row) / 8.0
					var r := 0.36 + 0.06 * row
					var y := CAP_Y + 0.12 + 0.22 * row
					var d := Vector3(sin(a), 0.0, cos(a))
					_leaf(st, d * r + Vector3(0, y, 0), d, 0.13, 0.26)
			_box(st, Vector3(0, CAP_Y + 0.7, 0), Vector3(1.0, 0.16, 1.0))
		1:
			_lathe(st, [[CAP_Y, 0.32], [CAP_Y + 0.12, 0.36], [CAP_Y + 0.22, 0.4]], 12)
			_box(st, Vector3(0, CAP_Y + 0.33, 0), Vector3(0.95, 0.2, 0.62))
			for sx: float in [-0.44, 0.44]:
				_lathe_x(st, Vector3(sx, CAP_Y + 0.27, 0), 0.15, 0.62)
			_box(st, Vector3(0, CAP_Y + 0.5, 0), Vector3(0.95, 0.12, 0.95))
		_:
			_lathe(st, [[CAP_Y, 0.31], [CAP_Y + 0.45, 0.47], [CAP_Y + 0.5, 0.47]], 8)
			_box(st, Vector3(0, CAP_Y + 0.57, 0), Vector3(0.98, 0.14, 0.98))
	# Yastık taşı (impost): başlığın üstünde, dört kemeri taşır
	_box(st, Vector3(0, IMPOST_Y - 0.19, 0), Vector3(1.18, 0.38, 1.18))
	st.generate_normals()
	return st.commit()


func _leaf(st: SurfaceTool, base: Vector3, out: Vector3, w: float, h: float) -> void:
	var side := Vector3(out.z, 0.0, -out.x) * w * 0.5
	var tip := base + Vector3(0, h, 0) + out * 0.12
	var mid := base + Vector3(0, h * 0.5, 0) + out * 0.03
	st.set_smooth_group(-1)
	for t in [[base - side, base + side, mid + side * 1.2], [base - side, mid + side * 1.2, mid - side * 1.2],
			[mid - side * 1.2, mid + side * 1.2, tip]]:
		st.add_vertex(t[0])
		st.add_vertex(t[1])
		st.add_vertex(t[2])
		st.add_vertex(t[0])
		st.add_vertex(t[2])
		st.add_vertex(t[1])
	st.set_smooth_group(0)


## İon salyangozu: cephe boyunca (z) uzanan yatık rulo, kesiti x-y düzleminde (c merkezli, r yarıçap)
func _lathe_x(st: SurfaceTool, c: Vector3, r: float, length: float) -> void:
	var n := 8
	for s in n:
		var a0 := TAU * s / n
		var a1 := TAU * (s + 1) / n
		var e0 := Vector3(cos(a0) * r, sin(a0) * r, 0)
		var e1 := Vector3(cos(a1) * r, sin(a1) * r, 0)
		var h := Vector3(0, 0, length * 0.5)
		st.add_vertex(c + e0 - h)
		st.add_vertex(c + e1 + h)
		st.add_vertex(c + e1 - h)
		st.add_vertex(c + e0 - h)
		st.add_vertex(c + e0 + h)
		st.add_vertex(c + e1 + h)


func _build_columns() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 532
	var shaft := _shaft_mesh(true)
	var shaft_r := _shaft_mesh(false)
	var caps: Array[Mesh] = [_capital_mesh(0), _capital_mesh(1), _capital_mesh(2)]
	var slots: Array = [[], [], []]
	var shaft_xf: Array[Transform3D] = []
	var shaft_col: Array[Color] = []
	var skip := {}
	for m: Array in MEDUSA:
		skip[Vector2i(m[0], m[1])] = true
	skip[Vector2i(HEN_EYE[0], HEN_EYE[1])] = true
	for i in NX:
		for j in NZ:
			var p := column(i, j)
			# Devşirme: tonu ve damarı her sütunda başka (beyaz Prokonnesos, gri, pembemsi, yeşilimsi)
			var tone := [Color("d8d4c8"), Color("c4c2bc"), Color("d6c4b8"), Color("b8beb4"), Color("cfc8b4")][rng.randi() % 5] as Color
			tone = tone.darkened(rng.randf_range(0.0, 0.12))
			var yaw := rng.randf() * TAU
			var xf := Transform3D(Basis(Vector3.UP, yaw), p)
			if not skip.has(Vector2i(i, j)):
				shaft_xf.append(xf)
				shaft_col.append(tone)
			var r := rng.randf()
			var kind := 0 if r < 0.55 else (1 if r < 0.8 else 2)
			(slots[kind] as Array).append([Transform3D(Basis(Vector3.UP, roundf(yaw / (PI * 0.5)) * PI * 0.5), p), tone.lightened(0.04)])
	_mm(shaft, shaft_xf, shaft_col, _marble_shader(false), false, "Shafts")
	_mm(shaft_r, shaft_xf, shaft_col, _marble_shader(true), true, "ShaftsReflected")
	_build_waterlines()
	for k in 3:
		var xs: Array[Transform3D] = []
		var cs: Array[Color] = []
		for s: Array in slots[k]:
			xs.append(s[0])
			cs.append(s[1])
		_mm(caps[k], xs, cs, _marble_shader(false), false, "Capitals%d" % k)
		_mm(caps[k], xs, cs, _marble_shader(true), true, "CapitalsReflected%d" % k)


## Su çizgisi: her sütunun suya girdiği yerde ince halka (tek MultiMesh, tek çizim): dipte koyu ıslak gölge, gövdeye
## değen yerde ince parlak menisküs, dışa doğru yumuşakça kaybolur. Sütun suyun içinden çıkar, üstünde durmaz.
func _build_waterlines() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 16
	var r0 := SHAFT_R + 0.005
	var r1 := SHAFT_R + 0.2
	for s in n:
		var a0 := TAU * s / n
		var a1 := TAU * (s + 1) / n
		var p := [Vector3(sin(a0) * r0, 0, cos(a0) * r0), Vector3(sin(a1) * r0, 0, cos(a1) * r0),
			Vector3(sin(a1) * r1, 0, cos(a1) * r1), Vector3(sin(a0) * r1, 0, cos(a0) * r1)]
		var uv := [Vector2(0, 0), Vector2(0, 0), Vector2(1, 0), Vector2(1, 0)]
		for k: int in [0, 2, 1, 0, 3, 2]:
			st.set_uv(uv[k])
			st.add_vertex(p[k])
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
void fragment() {
	float r = UV.x;
	float dark = (1.0 - smoothstep(0.0, 1.0, r)) * 0.35;
	float rim = 0.0;
	ALBEDO = mix(vec3(0.0, 0.01, 0.01), vec3(0.55, 0.6, 0.58), rim / max(0.001, rim + dark));
	ALPHA = clamp(dark + rim, 0.0, 0.8);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	var xs: Array[Transform3D] = []
	for i in NX:
		for j in NZ:
			var cp := column(i, j)
			if Vector2i(i, j) == Vector2i(MEDUSA[0][0], MEDUSA[0][1]) or Vector2i(i, j) == Vector2i(MEDUSA[1][0], MEDUSA[1][1]):
				continue
			xs.append(Transform3D(Basis(), Vector3(cp.x, WATER_Y + 0.012, cp.z)))
	mm.instance_count = xs.size()
	for k in xs.size():
		mm.set_instance_transform(k, xs[k])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Waterlines"
	add_child(mi)


## Su yüzeyine göre ters kopya: y → 2·WATER_Y − y
func _mirror(xf: Transform3D) -> Transform3D:
	var flip := Transform3D(Basis.from_scale(Vector3(1, -1, 1)), Vector3(0, 2.0 * WATER_Y, 0))
	return flip * xf


func _mm(mesh: Mesh, xfs: Array[Transform3D], cols: Array[Color], mat: Material, reflected: bool, nm: String) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for k in xfs.size():
		mm.set_instance_transform(k, _mirror(xfs[k]) if reflected else xfs[k])
		mm.set_instance_custom_data(k, cols[k])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.name = nm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if reflected else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)
	return mi


# ================================================================ tonozlar

func _brick_shader(reflected: bool, vault: bool) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode %s;
uniform float water_y = %f;
uniform float reflected = %f;
uniform float vault = %f;
uniform float caustic = 1.0;
uniform vec4 clear_zone = vec4(0.0, 0.0, 0.0, 0.0);
varying vec3 wp;
varying vec3 wn;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), u.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), u.x), u.y); }
// Kostik ağı: dalgaların topladığı ışık göze göze örülür, düğüm yerlerinde parlar (eskiden gürültünün eş yükselti çizgisiydi, tavanda şimşek gibi duruyordu)
float hucre(vec2 p, float t) {
	vec2 i = floor(p); vec2 f = p - i; float d = 9.0;
	for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y)); float a = h(i + g) * 6.2832;
		vec2 r = g + 0.5 + 0.42 * vec2(sin(t + a), cos(t * 0.8 + a * 1.7)) - f;
		d = min(d, dot(r, r));
	} }
	return sqrt(d);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
float bricks(vec2 p) {
	// İnce Bizans tuğlası (~4,5 cm) ve kalın harç: sıra yüksekliği 0,085 m, tuğla boyu 0,36 m
	float row = floor(p.y / 0.085);
	float x = p.x / 0.36 + (mod(row, 2.0) * 0.5);
	vec2 f = vec2(fract(x), fract(p.y / 0.085));
	float m = step(0.06, f.x) * step(0.44, f.y);
	return m;
}
void fragment() {
	if (reflected > 0.5 && clear_zone.w > 0.0) {
		float k = smoothstep(clear_zone.w * 0.55, clear_zone.w * 1.25, length(wp.xz - clear_zone.xz));
		if (k < h(floor(FRAGCOORD.xy))) { discard; }
	}
	float y = reflected > 0.5 ? 2.0 * water_y - wp.y : wp.y;
	vec2 uv;
	if (vault > 0.5) {
		uv = vec2(wp.x + wp.z * 0.02, wp.z * 0.9 + y * 0.6);
	} else {
		uv = abs(wn.x) > 0.5 ? vec2(wp.z, y) : vec2(wp.x, y);
	}
	float aa = clamp(length(fwidth(uv)) * 9.0, 0.0, 1.0);
	if (vault > 0.5) { aa = max(aa, 0.85); }
	float b = mix(bricks(uv), 0.82, aa);
	vec2 cell = vec2(floor(uv.x / 0.36 + 0.5 * mod(floor(uv.y / 0.085), 2.0)), floor(uv.y / 0.085));
	vec3 brick = mix(vec3(0.46, 0.25, 0.17), vec3(0.58, 0.36, 0.24), h(cell));
	brick *= 0.8 + 0.25 * n2(wp.xz * 0.7 + vec2(y));
	if (vault > 0.5) {
		brick = mix(vec3(0.44, 0.27, 0.19), vec3(0.6, 0.4, 0.28), n2(wp.xz * 0.6 + vec2(y * 0.3)));
		brick *= 0.88 + 0.18 * n2(wp.xz * 4.0);
	}
	vec3 mortar = vec3(0.62, 0.58, 0.50);
	vec3 col = mix(mortar, brick, b);
	// Nem lekeleri, kireç sızıntısı (tonozun tepesinden aşağı)
	float damp = smoothstep(0.55, 0.85, n2(wp.xz * 0.25 + vec2(3.1)));
	col = mix(col, col * vec3(0.45, 0.5, 0.42), damp * 0.6);
	float salt = smoothstep(0.7, 0.95, n2(vec2(wp.x * 1.3, wp.z * 1.3 + y * 0.2)));
	col = mix(col, vec3(0.82, 0.82, 0.76), salt * 0.3);
	// Duvar dibi: su çizgisi ve yosun
	float algae = 1.0 - smoothstep(water_y + 0.05, water_y + 0.7, y);
	col = mix(col, vec3(0.14, 0.2, 0.13), algae * 0.85);
	// Suyun tavana vuran kıpırtılı yansıması (kostik): ışığın vurduğu yerde dalgalanır
	if (vault > 0.5 && reflected < 0.5) {
		vec2 q = wp.xz + 0.35 * vec2(n2(wp.xz * 0.9 + TIME * 0.2), n2(wp.xz * 0.9 + 7.0 - TIME * 0.17));
		float c = min(hucre(q * 1.5, TIME * 0.9), hucre(q * 2.1 + 3.7, TIME * -0.7));
		c = pow(clamp(c * 1.55, 0.0, 1.4), 3.2) * (0.35 + 0.9 * n2(wp.xz * 0.55 + TIME * 0.1));
		col *= 1.0 + c * caustic * (1.0 - smoothstep(0.12, 0.5, length(fwidth(wp.xz))));
	}
	if (reflected > 0.5) {
		col *= vec3(0.55, 0.66, 0.64);
		if (!FRONT_FACING) { NORMAL = -NORMAL; }
	}
	ALBEDO = col;
	// Duvar ve payeler gölgede de tuğla olarak okunsun (fener konisinin dışında kapkara kalmasın): hafif dolgu
	if (vault < 0.5) { EMISSION = col * 0.07; }
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
""" % [_brick_cull(reflected, vault), WATER_Y, 1.0 if reflected else 0.0, 1.0 if vault else 0.0]
	var m := ShaderMaterial.new()
	m.shader = sh
	if vault and not reflected:
		_caustic_mats.append(m)
	if reflected:
		_reflected_mats.append(m)
	return m


## Yansıyan duvar kopyası iki yüzlü çizilir: aynalanmış payelerin ön yüzü ayıklanıyor, duvara yapışık arka yüzü
## (normali duvarın içine bakan, ışıksız) kalıyordu: su çizgisinin altında kapkara dikdörtgenler (denetim 2, D1).
## FRONT_FACING ile normal kameraya çevrilir; derinlik sınaması öndeki yüzü seçer.
func _brick_cull(reflected: bool, vault: bool) -> String:
	if not reflected:
		return "cull_back"
	return "cull_front" if vault else "cull_disabled"


## Çapraz tonoz: iki beşiğin ÜST yüzü (max). Eskiden min'di: her göz dört yanda kemer altına kadar inen bir kubbe kapağıydı;
## bakana dönük olmayan yarısı ayıklanınca kemerlerin üstünde kapkara delikler kalıyordu. Şimdi göz kenarları kemere
## oturur, sıralar arası açıktır (Yerebatan'daki gibi)
func _vault_h(u: float, v: float) -> float:
	return VAULT_H * maxf(sqrt(maxf(0.0, 1.0 - u * u)), sqrt(maxf(0.0, 1.0 - v * v)))


## Çapraz tonoz: iki beşik tonozun kesişimi; her göz 12 × 12 ızgara (aralık açıya göre eşit: ayakta sık, tepede seyrek). Kuyu gözlerinde tepede delik (kuyu bacası).
## Göz kenarlarında kemer bantları (tuğla kuşak). Normaller aşağı (içeriden görünür).
func _vault_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var holes := {}
	for w: Array in WELLS:
		holes[Vector2i(w[0], w[1])] = true
	var n := 12
	for bx in NX + 1:
		for bz in NZ + 1:
			var cx := -HALF_X + (bx + 0.5) * SX
			var cz := -HALF_Z + (bz + 0.5) * SZ
			var hole := holes.has(Vector2i(bx, bz))
			for a in n:
				for b in n:
					var u0 := -cos(PI * a / n)
					var u1 := -cos(PI * (a + 1) / n)
					var v0 := -cos(PI * b / n)
					var v1 := -cos(PI * (b + 1) / n)
					if hole and absf((u0 + u1) * 0.5) < 0.3 and absf((v0 + v1) * 0.5) < 0.3:
						continue
					var p := func(u: float, v: float) -> Vector3:
						return Vector3(cx + u * SX * 0.5, IMPOST_Y + _vault_h(u, v), cz + v * SZ * 0.5)
					var q00: Vector3 = p.call(u0, v0)
					var q10: Vector3 = p.call(u1, v0)
					var q01: Vector3 = p.call(u0, v1)
					var q11: Vector3 = p.call(u1, v1)
					# Aşağıdan görünür sarılım
					# (tersti: bütün tonozlar ayıklanıyor, kemerlerin arası kapkara boşluk görünüyordu)
					st.add_vertex(q00)
					st.add_vertex(q11)
					st.add_vertex(q10)
					st.add_vertex(q00)
					st.add_vertex(q01)
					st.add_vertex(q11)
	# Kemer bantları: sütun sıraları boyunca (x yönünde ve z yönünde) her aralıkta bir yarım daire şerit
	var seg := 12
	for j in range(-1, NZ + 1):
		var z := -HALF_Z + (j + 1) * SZ
		for bx in NX + 1:
			var x0 := -HALF_X + bx * SX
			_arch(st, Vector3(x0, 0, z), Vector3(x0 + SX, 0, z), Vector3(0, 0, 1), seg)
	for i in range(-1, NX + 1):
		var x := -HALF_X + (i + 1) * SX
		for bz in NZ + 1:
			var z0 := -HALF_Z + bz * SZ
			_arch(st, Vector3(x, 0, z0), Vector3(x, 0, z0 + SZ), Vector3(1, 0, 0), seg)
	st.generate_normals()
	return st.commit()


func _arch(st: SurfaceTool, a: Vector3, b: Vector3, side: Vector3, seg: int) -> void:
	var w := 0.26
	var drop := 0.16
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var prev_lo_l := Vector3.ZERO
	var prev_lo_r := Vector3.ZERO
	st.set_smooth_group(-1)
	for k in seg + 1:
		var u := -1.0 + 2.0 * k / seg
		var c := a.lerp(b, (u + 1.0) * 0.5)
		var hgt := IMPOST_Y + VAULT_H * sqrt(maxf(0.0, 1.0 - u * u)) * 0.985
		var l := c + side * w + Vector3(0, hgt, 0)
		var r := c - side * w + Vector3(0, hgt, 0)
		var lo_l := l - Vector3(0, drop, 0)
		var lo_r := r - Vector3(0, drop, 0)
		if k > 0:
			for quad: Array in [[prev_lo_l, lo_l, lo_r, prev_lo_r], [prev_l, l, lo_l, prev_lo_l], [prev_lo_r, lo_r, r, prev_r]]:
				st.add_vertex(quad[0])
				st.add_vertex(quad[1])
				st.add_vertex(quad[2])
				st.add_vertex(quad[0])
				st.add_vertex(quad[2])
				st.add_vertex(quad[3])
				st.add_vertex(quad[0])
				st.add_vertex(quad[2])
				st.add_vertex(quad[1])
				st.add_vertex(quad[0])
				st.add_vertex(quad[3])
				st.add_vertex(quad[2])
		prev_l = l
		prev_r = r
		prev_lo_l = lo_l
		prev_lo_r = lo_r
	st.set_smooth_group(0)


func _build_vaults() -> void:
	var mesh := _vault_mesh()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.name = "Vaults"
	mi.material_override = _brick_shader(false, true)
	add_child(mi)
	var rf := MeshInstance3D.new()
	rf.mesh = mesh
	rf.name = "VaultsReflected"
	rf.transform = _mirror(Transform3D.IDENTITY)
	rf.material_override = _brick_shader(true, true)
	rf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rf)


# ================================================================ duvarlar

func _build_walls() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := IMPOST_Y + VAULT_H + 0.4
	var y0 := WATER_Y - 0.1
	# İç yüzler (içeri bakar): kuzey, güney, batı, doğu
	var quads := [
		[Vector3(-HALF_X, y0, -HALF_Z), Vector3(HALF_X, y0, -HALF_Z), Vector3(HALF_X, top, -HALF_Z), Vector3(-HALF_X, top, -HALF_Z)],
		[Vector3(HALF_X, y0, HALF_Z), Vector3(-HALF_X, y0, HALF_Z), Vector3(-HALF_X, top, HALF_Z), Vector3(HALF_X, top, HALF_Z)],
		[Vector3(-HALF_X, y0, HALF_Z), Vector3(-HALF_X, y0, -HALF_Z), Vector3(-HALF_X, top, -HALF_Z), Vector3(-HALF_X, top, HALF_Z)],
		[Vector3(HALF_X, y0, -HALF_Z), Vector3(HALF_X, y0, HALF_Z), Vector3(HALF_X, top, HALF_Z), Vector3(HALF_X, top, -HALF_Z)],
	]
	st.set_smooth_group(-1)      # köşede iki duvarın normali karışmasın (tuğlanın dik derzleri siliniyordu)
	for q: Array in quads:
		st.add_vertex(q[0])
		st.add_vertex(q[2])
		st.add_vertex(q[1])
		st.add_vertex(q[0])
		st.add_vertex(q[3])
		st.add_vertex(q[2])
	# Duvar payeleri: her sütun sırasının duvara vardığı yerde yarım paye (kemerler buraya iner)
	for i in NX:
		for zs: float in [-HALF_Z, HALF_Z]:
			_box(st, Vector3(col_x(i), (y0 + IMPOST_Y) * 0.5, zs - signf(zs) * 0.2), Vector3(0.9, IMPOST_Y - y0, 0.4))
	for j in NZ:
		for xs: float in [-HALF_X, HALF_X]:
			_box(st, Vector3(xs - signf(xs) * 0.2, (y0 + IMPOST_Y) * 0.5, col_z(j)), Vector3(0.4, IMPOST_Y - y0, 0.9))
	st.generate_normals()
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.name = "Walls"
	mi.material_override = _brick_shader(false, false)
	add_child(mi)
	var rf := MeshInstance3D.new()
	rf.mesh = mesh
	rf.name = "WallsReflected"
	rf.transform = _mirror(Transform3D.IDENTITY)
	rf.material_override = _brick_shader(true, false)
	rf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rf)


# ================================================================ su

func _build_water() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, specular_schlick_ggx;
uniform vec4 deep : source_color = vec4(0.012, 0.03, 0.03, 1.0);
uniform vec4 murk : source_color = vec4(0.05, 0.11, 0.09, 1.0);
uniform float calm = 1.0;
// Işık tutulan yerde su berraklaşır (kandil, Medusa köşesi): dipteki taşlar seçilsin
uniform vec3 clear_pos = vec3(0.0, -999.0, 0.0);
uniform float clear_r = 0.0;
uniform sampler2D derinlik : hint_depth_texture, filter_nearest, repeat_disable;
// Uzak parıltı çizgisi: yatay bakışta su, uzaktaki sönük sisi ve kıpırtılı ışığı yansıtır (ufukta açık bir şerit)
uniform vec3 glint = vec3(0.0);
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), u.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), u.x), u.y); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 p = wp.xz;
	float e = 0.05;
	float t = TIME * 0.4;
	float a = n2(p * 2.2 + vec2(t, t * 0.6)) + 0.5 * n2(p * 5.3 - vec2(t * 0.7, -t));
	float ax = n2((p + vec2(e, 0.0)) * 2.2 + vec2(t, t * 0.6)) + 0.5 * n2((p + vec2(e, 0.0)) * 5.3 - vec2(t * 0.7, -t));
	float az = n2((p + vec2(0.0, e)) * 2.2 + vec2(t, t * 0.6)) + 0.5 * n2((p + vec2(0.0, e)) * 5.3 - vec2(t * 0.7, -t));
	vec3 nrm = normalize(vec3(-(ax - a) * 0.6 * calm, 1.0, -(az - a) * 0.6 * calm));
	NORMAL = normalize((VIEW_MATRIX * vec4(nrm, 0.0)).xyz);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(murk.rgb, deep.rgb, 0.5 + 0.5 * fres);
	// Yukarıdan bakınca bulanık su (dipteki taşlar ışıkla seçilir), yatay bakışta yansıma (alttaki ters sütunlar) baskın
	ALPHA = mix(0.62, 0.16, smoothstep(0.0, 0.85, fres));
	vec3 dip = vec3(0.0);
	if (clear_r > 0.0) {
		float cd = length(wp.xz - clear_pos.xz);
		ALPHA *= mix(0.55, 1.0, smoothstep(clear_r * 0.3, clear_r * 1.3, cd));
		// Berrak suyun yüzü yine de seçilsin: yayvan, kopuk kopuk kıpırdayan ışık kırışıkları (yüzey yokmuş gibi duruyordu)
		float q = n2(p * vec2(1.5, 3.4) + vec2(t * 0.8, -t * 0.5)) + 0.3 * n2(p * 6.0 - vec2(t, t * 0.7));
		float kir = (1.0 - smoothstep(0.0, 0.11, abs(q - 0.66))) * smoothstep(0.35, 0.8, n2(p * 0.9 + vec2(-t * 0.3, t * 0.2)));
		kir *= 1.0 - smoothstep(clear_r * 0.9, clear_r * 1.4, cd);
		ALBEDO = mix(ALBEDO, vec3(0.42, 0.5, 0.46), kir * 0.6);
		ALPHA = max(ALPHA, kir * 0.2);
		// Berrak suyun da kalınlığı var: ışık suda ne kadar yol aldıysa taş o kadar yeşile ve karanlığa gömülür; suyu yaran
		// taşın, sütunun, kayığın çevresinde ince parlak su çizgisi (taş yüzler havada, kupkuru duruyor gibiydi)
		vec4 dq = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, texture(derinlik, SCREEN_UV).x) * 2.0 - 1.0, 1.0);
		float yol = max(0.0, length(dq.xyz / dq.w) - length(VERTEX));
		float ic = 1.0 - smoothstep(clear_r * 0.8, clear_r * 1.25, cd);
		float em = 1.0 - exp(-yol * 0.42);
		ALBEDO = mix(ALBEDO, vec3(0.04, 0.115, 0.092), ic * em * 0.85);
		ALPHA = mix(ALPHA, max(ALPHA, 0.14 + 0.66 * em), ic);
		dip = vec3(0.006, 0.021, 0.017) * em * ic;
		float kiyi = (1.0 - smoothstep(0.012, 0.05 + 0.03 * n2(p * 7.0 + vec2(t, -t)), yol)) * ic;
		ALBEDO = mix(ALBEDO, vec3(0.5, 0.6, 0.55), kiyi * 0.6);
		ALPHA = max(ALPHA, kiyi * 0.42);
	}
	float sparkle = pow(n2(p * 3.1 + vec2(t * 1.7, -t * 1.3)), 5.0) * 2.5;
	float far = smoothstep(0.35, 0.95, fres);
	EMISSION = glint * far * (0.55 + sparkle) + dip;
	ROUGHNESS = 0.06;
	SPECULAR = 0.9;
	METALLIC = 0.0;
}
// Su dağınık ışığı az tutar: telefon feneri kameranın dibindeki suyu bej bir levha gibi aydınlatıyordu (denetim 3,
// ekranın altındaki bant). Dağınık katkı kısık ve sıkıştırılmış; parıltı (meşale, kandil yansıması) keskin kalır.
void light() {
	float ndl = max(dot(NORMAL, LIGHT), 0.0);
	vec3 l = ATTENUATION * LIGHT_COLOR / PI * ndl * 0.3;
	DIFFUSE_LIGHT += l / (vec3(1.0) + l / 0.25);
	vec3 hv = normalize(LIGHT + VIEW);
	vec3 s = ATTENUATION * LIGHT_COLOR * pow(max(dot(NORMAL, hv), 0.0), 220.0) * 0.6 * ndl;
	SPECULAR_LIGHT += s / (vec3(1.0) + s / 1.5);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	_water_mat = m
	var pm := PlaneMesh.new()
	pm.size = Vector2(HALF_X * 2.0, HALF_Z * 2.0)
	pm.subdivide_width = 0
	pm.subdivide_depth = 0
	water = MeshInstance3D.new()
	water.mesh = pm
	water.material_override = m
	water.position = Vector3(0, WATER_Y, 0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.name = "Water"
	add_child(water)
	# Suyun altındaki koyu dip (yansımanın ardında boşluk görünmesin): çok derinde düz siyah
	var floor_mi := MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(HALF_X * 2.0, HALF_Z * 2.0)
	floor_mi.mesh = fm
	floor_mi.position = Vector3(0, 2.0 * WATER_Y - IMPOST_Y - VAULT_H - 0.5, 0)
	floor_mi.material_override = Props.mat(Color("030505"), 0.0, false, "", false)
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mi)


# ================================================================ kuyular ve ışık huzmeleri

func _build_wells() -> void:
	var ps := Shader.new()
	ps.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 col : source_color = vec4(1.0, 0.9, 0.7, 1.0);
uniform float strength = 0.6;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 c = UV - vec2(0.5);
	float r = length(c) * 2.0;
	float ring = 0.5 + 0.5 * sin(r * 22.0 - TIME * 2.0);
	float a = (1.0 - smoothstep(0.0, 1.0, r)) * (0.75 + 0.25 * ring);
	// Kamera lekenin içindeyken (kuyudan düşüşün dibi) ekranın altını bej bir bant gibi kaplıyordu (denetim 3): yakında
	// söner, 4 m'den ötede tam
	a *= smoothstep(1.2, 4.0, length(wpos - CAMERA_POSITION_WORLD));
	ALBEDO = col.rgb * strength * a;
}
"""
	_pool_mat = ShaderMaterial.new()
	_pool_mat.shader = ps
	_dust_mat = StandardMaterial3D.new()
	_dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dust_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_dust_mat.albedo_color = Color(1.0, 0.92, 0.75, 0.6)
	_dust_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	# Yuvarlak, kenarı yumuşak zerre (kare dörtgen kameraya yakınken kutu gibi görünüyordu)
	var dg := Gradient.new()
	dg.set_color(0, Color(1, 1, 1, 1))
	dg.set_color(1, Color(1, 1, 1, 0))
	var dt := GradientTexture2D.new()
	dt.gradient = dg
	dt.fill = GradientTexture2D.FILL_RADIAL
	dt.fill_from = Vector2(0.5, 0.5)
	dt.fill_to = Vector2(0.5, 0.0)
	dt.width = 16
	dt.height = 16
	_dust_mat.albedo_texture = dt
	# Kameranın dibindeki zerre ekranda iri bir leke olmasın: 0,5 m'den yakında görünmez, 1,6 m'de tam
	_dust_mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	_dust_mat.distance_fade_min_distance = 0.5
	_dust_mat.distance_fade_max_distance = 1.6
	var stone := Props.mat(Color("4a463e"), 0.0, false, "", false)
	var crown := IMPOST_Y + VAULT_H
	for wi in WELLS.size():
		var w: Array = WELLS[wi]
		var c := bay(w[0], w[1])
		var cellar := wi == 1          # Yakovos'un kuyusu: evin kilerine açılır (gün ışığı yok)
		# Baca: tonozun tepesinden 5 m yukarı, içi örme taş (sıra sıra, harçlı, aşağısı ıslak ve yosunlu); dipte tonoza
		# açılan ağız genişler (inerken "kuyu daralır, bu genişliyor"); ağzında gün ışığı
		var shaft := MeshInstance3D.new()
		var sst := SurfaceTool.new()
		sst.begin(Mesh.PRIMITIVE_TRIANGLES)
		_lathe(sst, [[-0.7, 1.05], [0.0, 0.86], [0.6, 0.66], [1.2, 0.6], [5.0, 0.56]], 40, Vector3.ZERO, true)
		sst.generate_normals()
		shaft.mesh = sst.commit()
		shaft.position = Vector3(c.x, crown - 0.4, c.z)
		shaft.material_override = _well_stone_mat()
		shaft.name = "WellShaft%d" % wi
		if cellar:
			_exit_shaft_mat = shaft.material_override
			_exit_shaft_mat.set_shader_parameter("agiz_y", crown + 4.6)
		add_child(shaft)
		if cellar:
			_build_cellar(c, crown)
		var sky := MeshInstance3D.new()
		var dm := PlaneMesh.new()
		dm.size = Vector2(1.24, 1.24)
		sky.mesh = dm
		sky.position = Vector3(c.x, crown + 4.6, c.z)
		sky.material_override = _agiz_mat()
		sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if cellar:
			sky.free()          # Yakovos'un kuyusu kilere açılır: üstte kilerin döşemesi ve ışığı (_build_cellar)
			continue
		add_child(sky)
		# Huzme: kuyu ağzından suya inen ışık kartı (dikey eksende kameraya döner; ortası parlak, kenarları ve dibi
		# saydam). Silindir huzme bu ışıkta "aydınlık bir sütun" gibi okunuyordu.
		var top_p := Vector3(c.x, crown + 1.2, c.z)
		var bot_p := Vector3(c.x, WATER_Y, c.z)
		var tilt := Vector3.ZERO
		var beam := MeshInstance3D.new()
		var bq := QuadMesh.new()
		bq.size = Vector2(3.0, top_p.y - bot_p.y)
		beam.mesh = bq
		beam.position = (top_p + bot_p) * 0.5
		beam.material_override = _beam_card_mat()
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.name = "Beam"
		add_child(beam)
		var pool := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(3.2, 3.2)
		pool.mesh = qm
		pool.rotation_degrees = Vector3(-90, 0, 0)
		pool.position = bot_p + Vector3(0, 0.02, 0)
		pool.material_override = _pool_mat
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pool)
		var dust := CPUParticles3D.new()
		dust.amount = 36
		dust.lifetime = 9.0
		dust.preprocess = 9.0
		dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		dust.emission_box_extents = Vector3(0.55, (crown - WATER_Y) * 0.45, 0.55)
		dust.visibility_aabb = AABB(Vector3(-2, -6, -2), Vector3(4, 12, 4))
		dust.direction = Vector3(0.2, -1, 0.1)
		dust.spread = 60.0
		dust.gravity = Vector3(0, -0.01, 0)
		dust.initial_velocity_min = 0.02
		dust.initial_velocity_max = 0.08
		dust.scale_amount_min = 0.6
		dust.scale_amount_max = 1.4
		var qd := QuadMesh.new()
		qd.size = Vector2(0.018, 0.018)
		qd.material = _dust_mat
		dust.mesh = qd
		dust.position = (top_p + bot_p) * 0.5 + Vector3(0, -1.0, 0)
		add_child(dust)
		beams.append({"pos": bot_p, "beam": beam, "pool": pool, "dust": dust, "sky": sky, "well": Vector2i(w[0], w[1])})
	for k in 2:
		var l := OmniLight3D.new()
		l.light_color = Color("ffe0b0")
		l.light_energy = 0.9
		l.omni_range = 10.0
		l.omni_attenuation = 1.2
		l.shadow_enabled = false
		l.name = "BeamLight%d" % k
		add_child(l)
		_beam_lights.append(l)
	# Ip ve kova: üç kuyudan suya sarkan halat (biri kopuk: Eudokia'nın)
	var rope_mat := Props.mat(Color("8a7450"), 0.0, false, "", false)
	for k in [2, 3, 6]:
		var c := bay(WELLS[k][0], WELLS[k][1])
		var len := crown + 4.6 - WATER_Y - 0.8      # ipin tepesi kuyunun ağzında
		var r := MeshInstance3D.new()
		var rm := CylinderMesh.new()
		rm.top_radius = 0.018
		rm.bottom_radius = 0.018
		rm.height = len
		rm.radial_segments = 5
		r.mesh = rm
		r.material_override = rope_mat
		r.position = Vector3(c.x + 0.2, WATER_Y + 0.8 + len * 0.5, c.z)
		add_child(r)
		ipler.append({"well": Vector2i(WELLS[k][0], WELLS[k][1]), "rope": r, "bucket": _bucket(Vector3(c.x + 0.2, WATER_Y + 0.55, c.z)), "tepe": WATER_Y + 0.8 + len})
	# Eudokia'nın kuyusu: ağzından sızan gün ışığı bacanın taşlarını ve ipi aydınlatır (iniş anı karanlıkta kalmasın)
	var wl := OmniLight3D.new()
	wl.light_color = Color("ffe6c0")
	wl.light_energy = 1.2
	wl.omni_range = 6.0
	wl.shadow_enabled = false
	var fw0 := bay(WELLS[0][0], WELLS[0][1])
	wl.position = Vector3(fw0.x, crown + 3.6, fw0.z)
	wl.name = "WellMouthLight"
	add_child(wl)
	# Eudokia'nın kuyusu: kopuk ip ucu tepede sallanır
	var fc := bay(WELLS[0][0], WELLS[0][1])
	var stub := MeshInstance3D.new()
	var sm2 := CylinderMesh.new()
	sm2.top_radius = 0.018
	sm2.bottom_radius = 0.012
	sm2.height = 4.2
	sm2.radial_segments = 5
	stub.mesh = sm2
	stub.material_override = rope_mat
	stub.position = Vector3(fc.x - 0.04, crown + 2.6, fc.z - 0.3)      # inenin gözünün önünde: alt parçası bölümde eklenir, kopunca düşer
	stub.name = "BrokenRope"
	add_child(stub)


## Kuyunun ağzından görünen gök: açık mavi, bir yanı güneşli; önünde çatkının kirişi, makara ve ip (dümdüz gri daireydi)
static var _agiz_m: ShaderMaterial
static func _agiz_mat() -> ShaderMaterial:
	if _agiz_m:
		return _agiz_m
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform float gun = 1.0;      // 0: gece (Cistern.daylight)
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec3 gok = mix(vec3(0.42, 0.62, 0.86), vec3(1.0, 0.97, 0.88), smoothstep(-0.9, 1.0, dot(p, vec2(0.7, 0.5))));
	float bulut = smoothstep(0.35, 0.9, 0.5 + 0.5 * sin(p.x * 5.0 + sin(p.y * 4.0) * 1.4) * cos(p.y * 3.0 + 0.6));
	gok = mix(gok, vec3(1.0), bulut * 0.45);
	float kiris = 1.0 - smoothstep(0.085, 0.11, abs(p.y + 0.02));
	float makara = 1.0 - smoothstep(0.17, 0.2, max(abs(p.x - 0.12) * 1.5, abs(p.y + 0.02)));
	float kol = 1.0 - smoothstep(0.1, 0.13, length(p - vec2(-0.86, -0.02)));
	vec2 yp = floor(p * 26.0);      // gece göğü: koyu lacivert, birkaç yıldız
	float yildiz = step(0.965, fract(sin(dot(yp, vec2(12.9898, 78.233))) * 43758.5453)) * (1.0 - smoothstep(0.1, 0.3, length(fract(p * 26.0) - 0.5)));
	vec3 col = mix(mix(vec3(0.012, 0.018, 0.035) + vec3(0.5) * yildiz, gok * 1.7, gun), vec3(0.05, 0.035, 0.025) * mix(0.15, 1.0, gun), max(max(kiris, makara), kol));
	ALBEDO = col * (1.0 - smoothstep(0.9, 1.0, r));
}
"""
	_agiz_m = ShaderMaterial.new()
	_agiz_m.shader = sh
	return _agiz_m


## Kuyu bacasının örme taşı: yerel koordinatta silindirik doku (sıra ~26 cm, taş ~42 cm), harç, ıslaklık ve yosun aşağıda
func _well_stone_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 lp;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), u.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), u.x), u.y); }
// Dolgu: tırmanış bacasında (kilerin ışığı yanınca) duvar karanlıkta kaybolmasın; yukarıdan aşağı solan gün ışığı
uniform float fill = 0.0;
uniform float fill_top = 5.0;
// Kilerden aşağı bakarken bacanın içi derine doğru kararır (kendi ışığıyla parlayan düz tuğla gibiydi); tırmanan görmez
uniform float agiz_y = 100000.0;
varying float wy;
void vertex() { lp = VERTEX; wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }
void fragment() {
	float ac = (atan(lp.x, lp.z) + 3.14159) / 6.28318;
	float arc = ac * 3.9;
	float egri = n2(vec2(ac * 14.0, lp.y * 3.0)) - 0.5;
	float sira = lp.y / 0.235 + egri * 0.16;
	float row = floor(sira);
	float adet = 8.0 + floor(h(vec2(row, 7.0)) * 3.0);      // sırada 8–10 taş: dikiş tam sayıda kapanır
	float x = ac * adet + h(vec2(row, 3.0)) + (n2(vec2(ac * 9.0 + row * 3.7, lp.y * 7.0)) - 0.5) * 0.10;
	vec2 f = vec2(fract(x), fract(sira));
	vec2 cell = vec2(mod(floor(x), adet), row);
	vec2 e = min(f, 1.0 - f) * vec2(3.9 / adet, 0.235);      // derze uzaklık (m)
	float puruz = n2(vec2(arc, lp.y) * 38.0) * 0.6 + n2(vec2(arc, lp.y) * 90.0) * 0.4;
	float kenar = min(e.x, e.y) + (puruz - 0.5) * 0.010;
	float face = smoothstep(0.003, 0.013, kenar);
	vec3 stone = mix(vec3(0.33, 0.295, 0.24), vec3(0.50, 0.45, 0.365), h(cell));
	stone = mix(stone, vec3(0.42, 0.33, 0.26), step(0.86, h(cell + 5.0)) * 0.6);
	stone *= (0.72 + 0.34 * n2(vec2(arc, lp.y) * 9.0 + cell)) * (0.78 + 0.42 * puruz);
	stone *= 0.74 + 0.26 * smoothstep(0.0, 0.045, kenar);      // taşın kenarı yuvarlanır
	vec3 col = mix(vec3(0.17, 0.15, 0.125) * (0.7 + 0.5 * puruz), stone, face);
	float wet = 1.0 - smoothstep(-0.6, 2.4, lp.y);
	col = mix(col, col * vec3(0.45, 0.52, 0.46), wet * 0.75);
	float moss = smoothstep(0.55, 0.85, n2(vec2(arc * 2.5, lp.y * 1.7))) * wet;
	col = mix(col, vec3(0.10, 0.17, 0.09), moss * 0.7);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	// Taşların kabarıklığı: harç derzinde normal içe kırılır
	float kab = (1.0 - smoothstep(0.0, 0.035, e.y)) * (f.y < 0.5 ? -0.45 : 0.45);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((puruz - 0.5) * 0.5, kab + (n2(vec2(arc, lp.y) * 38.0 + 11.0) - 0.5) * 0.5, 0.0, 0.0)).xyz);
	if (CAMERA_POSITION_WORLD.y > agiz_y + 0.4) {
		float dip = smoothstep(agiz_y - 1.0, agiz_y + 0.25, wy);
		col *= dip * dip;
	}
	ALBEDO = col;
	EMISSION = col * fill * mix(0.25, 1.0, smoothstep(-0.5, fill_top, lp.y)) * vec3(1.0, 0.92, 0.8);
	ROUGHNESS = 0.95 - 0.4 * wet;
	SPECULAR = 0.2 + 0.3 * wet;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


## Yakovos'un evinin kileri (çıkış kuyusunun üstü): tahta döşeme (tek tek kalaslar), ortasında kuyu bileziği; batı
## duvarında iki raf turşu küpü, kuzeyde asılı sarımsak/soğan örgüleri ve çuvallar, güneybatı köşede fıçı; güneyde içeri
## açılmış kapıdan avlunun gün ışığı ve döşemeye düşen ışık lekesi; tavanda kirişler. Kuyuda demir basamaklar (bacada).
## İp merdiven (tonozdan suya) ayrı ağ: tırmanış başlayınca salınır (ladder_down); Medusa'ya bakarken kadrajı kapatmaz.
## Kilerin ışıkları tırmanışta yanar (cellar_on).
func _build_cellar(c: Vector3, crown: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y0 := crown + 4.6
	var W := 3.6
	var H := 2.5
	var hw := W * 0.5
	var hole := 0.65
	# Kuyu bileziği: yuvarlak, üst kenarı pahlı alçak taş halka (dört düz taş üstten "boş bej levha" gibi okunuyordu,
	# denetim 3 k21); yanında yere indirilmiş tahta kapak
	_bilezik(Vector3(c.x, y0, c.z))
	_kuyu_dosemesi(Vector3(c.x, y0, c.z))
	_kiler_esya(c, y0, W, H, hole)
	# Bacada demir basamaklar (kuzey yüzde): paslı, kalın
	var top := crown - 0.3      # ip merdiven ilk demir basamağa bağlı (27 cm aşağıda boşlukta başlıyordu)
	st.set_color(Color("a08068"))
	var yy3 := crown - 0.25      # ip merdivenin basamak sırasını sürdürür (BASAMAK_ARA): tırmanan elin aralığı değişmez
	while yy3 < y0 - 0.2:
		_box(st, Vector3(c.x, yy3, c.z - 0.5), Vector3(0.44, 0.05, 0.12))
		# Ayaklar bacanın taşına girer: baca ağza doğru genişler, boyları o yükseklikteki yarıçaptan (_build_wells'teki torna)
		var bh := yy3 - (crown - 0.4)
		var br := lerpf(0.86, 0.66, clampf(bh / 0.6, 0.0, 1.0)) if bh < 0.6 else (lerpf(0.66, 0.6, (bh - 0.6) / 0.6) if bh < 1.2 else lerpf(0.6, 0.56, (bh - 1.2) / 3.8))
		var arka := sqrt(br * br - 0.04) + 0.05
		for sx: float in [-0.2, 0.2]:
			_box(st, Vector3(c.x + sx, yy3 + 0.01, c.z - (0.5 + arka) * 0.5), Vector3(0.04, 0.06, arka - 0.5))
		yy3 += BASAMAK_ARA
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.name = "Cellar"
	add_child(mi)
	# İp merdiven: tonozun ağzından suya (ayrı ağ; tepesi dayanak, salınınca aşağı uzanır)
	var lst := SurfaceTool.new()
	lst.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bot := MERDIVEN_DIP + 0.1
	lst.set_color(Color("8a7450"))
	for sx: float in [-0.22, 0.22]:
		_box(lst, Vector3(sx, -(top - bot) * 0.5, 0), Vector3(0.03, top - bot, 0.03))
		# Basamağa iki kez dolanan ip ve altında düğümü (basamak ipin 8 cm gerisinde, 12 cm derin, 5 cm kalın)
		for dx: float in [-0.02, 0.02]:
			for q: Array in [[Vector3(0, 0.038, -0.08), Vector3(0.028, 0.026, 0.19)], [Vector3(0, -0.038, -0.08), Vector3(0.028, 0.026, 0.19)], [Vector3(0, 0, 0.0), Vector3(0.028, 0.1, 0.028)], [Vector3(0, 0, -0.16), Vector3(0.028, 0.1, 0.028)]]:
				_box(lst, Vector3(sx + dx, 0, 0) + (q[0] as Vector3), q[1])
		_box(lst, Vector3(sx, -0.09, 0), Vector3(0.062, 0.05, 0.056))
	lst.set_color(Color("7a5a38"))
	var yy2 := 0.2
	while yy2 < top - bot:
		_box(lst, Vector3(0, -(top - bot) + yy2, 0), Vector3(0.5, 0.045, 0.06))
		yy2 += BASAMAK_ARA
	lst.generate_normals()
	_rope_ladder = MeshInstance3D.new()
	_rope_ladder.mesh = lst.commit()
	_rope_ladder.material_override = m
	_rope_ladder.position = Vector3(c.x, top, c.z - 0.42)
	_rope_ladder.name = "RopeLadder"
	_rope_ladder.visible = false
	add_child(_rope_ladder)
	# Kapının ardında avlunun gün ışığı: duvara sıvalı parlak düzlem değil, alt yarısı taş avlu, üstü sıvalı karşı
	# duvar (yumuşak, kısık); döşemeye düşen ışık lekesi; kilerin ışıkları
	var door := MeshInstance3D.new()
	var dq := QuadMesh.new()
	dq.size = Vector2(3.6, 4.0)      # altı eşiğin 1,45 m aşağısına iner: 2,8 m iken eşikle avlu arasında koyu bir boşluk görünüyordu
	door.mesh = dq
	door.position = Vector3(c.x, y0 + 0.55, c.z + hw + 0.9)      # kapıya yapışık küçük levhanın kenarından boşluk görünüyordu
	door.rotation_degrees = Vector3(0, 180, 0)
	var dsh := Shader.new()
	dsh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float gun = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float zarf(vec2 e) { return smoothstep(0.6, 0.3, abs(e.x - 2.2 - 0.35 * sin(e.y * 1.7)) - 0.075 * e.y); }
// Yapraklar (x: örtü, y: ton): her göze kendi yönünde sivri bir yaprak, üsttekiler alttakileri örter. tur 0: asma, 1: saksı (orta, yarıçap)
vec2 yapraklar(vec2 e, float sik, int tur, vec2 orta) {
	vec2 p = e * sik; vec2 i = floor(p); vec2 f = p - i; vec2 r = vec2(0.0); float ust = -1.0;
	for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y)); float a = h(i + g); float b = h(i + g + 17.0);
		vec2 m = g + 0.15 + 0.7 * vec2(a, b);
		vec2 yer = (i + m) / sik;
		float var_mi = tur == 0 ? zarf(yer) * 0.92 : step(length((yer - orta) * vec2(1.0, 0.85)), 0.25);
		if (h(i + g + 41.0) > var_mi) { continue; }
		float t = 6.28 * fract(a * 7.0 + b * 3.0);
		vec2 d = mat2(vec2(cos(t), sin(t)), vec2(-sin(t), cos(t))) * (f - m);
		float k = 1.0 - abs(d.x) * 1.35 - d.y * d.y * 4.6 / max(0.25, 1.0 - 0.9 * d.x);
		if (k > 0.12 && b > ust) { ust = b; r = vec2(1.0, (0.35 + 0.65 * a) * mix(0.72, 1.0, smoothstep(0.0, 0.05, abs(d.y))) * mix(0.8, 1.0, smoothstep(0.12, 0.3, k))); }
	} }
	return r;
}
void fragment() {
	// Metre: levha göze 2,7 m; avlu döşemesi, 9 m ötede komşunun evi (taş alt kat, tuğla kuşak, sıvalı üst kat, pencere), asma ve saksılar
	float X = (UV.x - 0.5) * 3.6;
	float Y = (1.0 - UV.y) * 4.0 - 1.45;
	float uz = 4.32 / max(1.6 - Y, 0.05);
	vec2 g = vec2(X * uz / 2.7 * 1.7, uz * 1.9);
	g.x += 0.5 * mod(floor(g.y), 2.0) + 0.4 * h(vec2(floor(g.y), 3.0));
	vec2 f = fract(g);
	float derz = smoothstep(0.0, 0.13, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
	vec3 yer = vec3(0.74, 0.66, 0.53) * (0.76 + 0.3 * h(floor(g))) * mix(0.62, 1.0, derz);
	vec2 e = vec2(X * 3.33, (Y - 1.12) / 0.3);
	vec2 w = vec2(e.x * 1.5, e.y * 2.9);
	w.x += 0.5 * mod(floor(w.y), 2.0) + 0.45 * h(vec2(floor(w.y), 8.0));
	vec2 wf = fract(w);
	float wd = smoothstep(0.0, 0.12, min(min(wf.x, 1.0 - wf.x) * 1.7, min(wf.y, 1.0 - wf.y)));
	vec3 tasd = vec3(0.60, 0.53, 0.43) * (0.74 + 0.36 * h(floor(w))) * mix(0.62, 1.0, wd);
	vec3 siva = vec3(0.82, 0.68, 0.50) * (0.9 + 0.12 * h(floor(e * 9.0)) * 0.5 + 0.05 * sin(e.x * 3.0 + e.y));
	vec3 tugla = vec3(0.60, 0.33, 0.23) * mix(0.6, 1.0, smoothstep(0.0, 0.2, fract(e.y * 10.0))) * (0.85 + 0.25 * h(floor(vec2(e.x * 3.3 + 0.5 * mod(floor(e.y * 10.0), 2.0), e.y * 10.0))));
	vec3 ev = mix(tasd, tugla, step(1.95, e.y));
	ev = mix(ev, siva, step(2.25, e.y));
	for (int k = 0; k < 2; k++) {      // iki pencere: karanlık boşluk, ahşap çerçeve, açık mavi-gri kepenkler
		vec2 q = e - vec2(k == 0 ? -1.5 : 1.25, 3.15);
		ev = mix(ev, vec3(0.30, 0.40, 0.42) * (0.8 + 0.2 * step(0.5, fract(q.x * 6.0))), step(abs(q.x), 0.88) * step(abs(q.y), 0.52));
		ev = mix(ev, vec3(0.36, 0.24, 0.15), step(abs(q.x), 0.45) * step(abs(q.y), 0.58));
		ev = mix(ev, vec3(0.10, 0.08, 0.07), step(abs(q.x), 0.36) * step(abs(q.y), 0.5) * step(0.035, abs(q.x)));
	}
	vec2 kq = e - vec2(-0.1, 0.0);      // komşunun kapısı
	ev = mix(ev, vec3(0.72, 0.62, 0.48), step(abs(kq.x), 0.66) * step(kq.y, 1.85));
	ev = mix(ev, vec3(0.33, 0.21, 0.13) * (0.75 + 0.3 * step(0.12, fract(kq.x * 4.5))), step(abs(kq.x), 0.5) * step(kq.y, 1.7));
	ev *= mix(0.62, 1.0, smoothstep(-0.12, 0.12, e.y * 0.55 + 1.35 - e.x * 0.6));      // komşu damın gölgesi
	ev *= 1.0 - 0.45 * zarf(e + vec2(0.06, 0.08));      // asmanın duvara gölgesi
	float govde = abs(e.x - 2.2 - 0.35 * sin(e.y * 1.7) + 0.04 * sin(e.y * 9.0));
	ev = mix(ev, vec3(0.27, 0.19, 0.12) * (0.8 + 0.4 * h(floor(e * vec2(40.0, 6.0)))), step(govde, 0.05));
	vec2 yp = yapraklar(e, 7.3, 0, vec2(0.0));      // arkadaki gölgeli yapraklar
	ev = mix(ev, mix(vec3(0.06, 0.10, 0.04), vec3(0.17, 0.25, 0.09), yp.y), yp.x);
	yp = yapraklar(e, 5.5, 0, vec2(0.0));
	ev = mix(ev, mix(vec3(0.13, 0.21, 0.07), vec3(0.40, 0.49, 0.19), yp.y), yp.x);
	ev *= mix(0.55, 1.0, smoothstep(0.0, 0.3, e.y));
	yer *= mix(0.6, 1.0, smoothstep(1.13, 1.04, Y));
	vec3 col = mix(yer, ev, step(1.12, Y));
	for (int k = 0; k < 3; k++) {      // duvar dibinde saksılar
		vec2 q = e - vec2(-2.35 + float(k) * 0.55 + (k == 2 ? 2.5 : 0.0), -0.25);
		col = mix(col, vec3(0.62, 0.34, 0.21) * (1.1 - 1.2 * abs(q.x + 0.05)), step(abs(q.x), 0.15 + 0.12 * q.y) * step(0.0, q.y) * step(q.y, 0.42));
		if (abs(q.x) < 0.5 && q.y > 0.1 && q.y < 1.2) {
			vec2 sy = yapraklar(e, 8.5, 1, e - q + vec2(0.0, 0.62));
			col = mix(col, vec3(0.09, 0.14, 0.05), step(length((q - vec2(0.0, 0.6)) * vec2(1.0, 0.85)), 0.2));
			col = mix(col, mix(vec3(0.13, 0.22, 0.07), vec3(0.36, 0.50, 0.20), sy.y), sy.x);
		}
	}
	ALBEDO = col * mix(vec3(0.035, 0.045, 0.075), vec3(1.0), gun);
}
"""
	var dmat := ShaderMaterial.new()
	dmat.shader = dsh
	_kiler_kapi_mat = dmat
	door.material_override = dmat
	door.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	door.name = "CellarDoorView"
	add_child(door)
	_cellar_glow.append(door)
	var shaft_beam := MeshInstance3D.new()
	var bq := QuadMesh.new()
	bq.size = Vector2(1.1, y0 - crown + 0.6)
	shaft_beam.mesh = bq
	shaft_beam.position = Vector3(c.x, (y0 + crown - 0.6) * 0.5, c.z)
	shaft_beam.material_override = _beam_card_mat()
	shaft_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shaft_beam.visible = false
	add_child(shaft_beam)
	_cellar_glow.append(shaft_beam)
	var patch := MeshInstance3D.new()
	var pq := QuadMesh.new()
	pq.size = Vector2(1.0, 0.74)      # 1,5 m iken kuyunun ağzına taşıyor, bileziğin içinde saydam bir levha duruyordu
	patch.mesh = pq
	patch.rotation_degrees = Vector3(-90, 0, 0)
	patch.position = Vector3(c.x - 0.12, y0 + 0.012, c.z + hw - 0.42)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var pg := Gradient.new()
	pg.set_color(0, Color(1.0, 0.86, 0.6, 0.0))
	pg.set_color(1, Color(1.0, 0.86, 0.6, 0.8))
	var pt := GradientTexture2D.new()
	pt.gradient = pg
	pt.fill_from = Vector2(0.5, 0.0)
	pt.fill_to = Vector2(0.5, 1.0)
	pmat.albedo_texture = pt
	pmat.texture_repeat = false      # tekrar açıkken uzak kenarda parlak ince bir çizgi çıkıyordu
	patch.material_override = pmat
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.visible = false
	patch.name = "CellarSunPatch"
	add_child(patch)
	_cellar_glow.append(patch)
	cellar_light = OmniLight3D.new()
	cellar_light.light_color = Color("ffe2b8")
	cellar_light.light_energy = 0.36      # oda baştan başa aynı parlaklıktaydı: ışık kapıdan gelir, dip ve köşeler loş
	cellar_light.omni_range = 10.0
	cellar_light.omni_attenuation = 0.6
	cellar_light.shadow_enabled = false
	cellar_light.position = Vector3(c.x + 1.15, y0 + 2.1, c.z - 0.5)      # açık kapı kanadının içe bakan yüzü de ışık alsın
	cellar_light.visible = false
	cellar_light.name = "CellarLight"
	add_child(cellar_light)
	_cellar_door_light = OmniLight3D.new()
	_cellar_door_light.light_color = Color("fff0d8")
	_cellar_door_light.light_energy = 1.0      # güneşin vurduğu döşemeden yansıyan ışık (güneşin kendisi: _kiler_gunesi)
	_cellar_door_light.omni_range = 3.6
	_cellar_door_light.shadow_enabled = false
	_cellar_door_light.position = Vector3(c.x - 0.15, y0 + 0.75, c.z + hw - 0.55)
	_cellar_door_light.visible = false
	_cellar_door_light.name = "CellarDoorLight"
	add_child(_cellar_door_light)
	_kiler_gunesi(Vector3(c.x, y0, c.z), hw, H)


## Kapıdan eğik giren sabah güneşi: dar ışık konisi kuyunun bileziğine ve döşemeye vurur; havadaki toz hüzmeyi görünür kılar.
## Hüzme yatak_model.gd HUZME'nin yöntemi: kapı boşluğunun ışını dışbükey cisim, bakışın içinde kaldığı yol hesaplanır (örnekleme yok).
func _kiler_gunesi(o: Vector3, hw: float, H: float) -> void:
	var yon := Vector3(-0.24, -0.62, -0.75).normalized()
	_kiler_gunes = SpotLight3D.new()
	_kiler_gunes.name = "KilerGunesi"
	_kiler_gunes.light_color = Color("ffdca4")
	_kiler_gunes.light_energy = KILER_GUNES
	_kiler_gunes.spot_range = 7.0
	_kiler_gunes.spot_attenuation = 0.5
	_kiler_gunes.spot_angle = 15.0
	_kiler_gunes.spot_angle_attenuation = 0.8
	_kiler_gunes.shadow_enabled = false
	var kapi := o + Vector3(-0.02, 1.0, hw)
	_kiler_gunes.visible = false
	add_child(_kiler_gunes)
	_kiler_gunes.transform = Transform3D(Basis.looking_at(yon, Vector3.UP), kapi - yon * 2.6)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
uniform sampler2D derinlik : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 oda;
uniform vec3 yon;
uniform float zw;
uniform float guc = 1.0;
varying vec3 dn;
void vertex() { dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float gur(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void kes(float a, float b, inout vec2 t) {      // a + b*t >= 0
	if (abs(b) < 1e-6) { if (a < 0.0) { t.y = t.x - 1.0; } return; }
	float q = -a / b;
	if (b > 0.0) { t.x = max(t.x, q); } else { t.y = min(t.y, q); }
}
void fragment() {
	vec3 g = INV_VIEW_MATRIX[3].xyz;
	vec3 v = normalize(dn - g);
	vec4 d = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, texture(derinlik, SCREEN_UV).x) * 2.0 - 1.0, 1.0);
	float tm = length(d.xyz / d.w);
	vec3 o = g - oda;
	vec2 s = yon.xy / yon.z;
	vec2 a = o.xy - s * (o.z - zw);
	vec2 b = v.xy - s * v.z;
	float top = 0.0;
	for (int k = 0; k < 5; k++) {      // iç içe beş kapı boşluğu: kenar yumuşak
		float e = float(k) * 0.045 - 0.05;
		vec4 r = vec4(-0.49 + e, 0.06 + e, 0.45 - e, 1.97 - e);
		vec2 t = vec2(0.0, tm);
		kes(a.x - r.x, b.x, t); kes(r.z - a.x, -b.x, t); kes(a.y - r.y, b.y, t); kes(r.w - a.y, -b.y, t);
		kes(zw - o.z, -v.z, t); kes(o.y, v.y, t); kes(o.z + zw, v.z, t);
		vec3 p = o + v * (0.5 * (t.x + t.y));
		top += max(t.y - t.x, 0.0) * exp(-0.35 * (zw - p.z)) * (0.66 + 0.68 * gur(p * 3.1 + vec3(TIME * 0.05, -TIME * 0.03, TIME * 0.02)));
	}
	float ca = dot(v, -yon);      // toz ışığı ileri saçar: kapıya bakınca hüzme belirginleşir
	vec3 c = vec3(1.0, 0.78, 0.47) * (1.0 - exp(-top / 5.0 * 0.21 * (0.55 + 0.9 * smoothstep(-0.2, 0.9, ca)))) * guc;
	ALBEDO = max(c + (h3(vec3(FRAGCOORD.xy, 1.0)) - 0.5) / 512.0, vec3(0.0));
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.render_priority = 10
	m.set_shader_parameter("oda", o)
	m.set_shader_parameter("yon", yon)
	m.set_shader_parameter("zw", hw)
	_kiler_huzme = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(hw * 2.0, H, hw * 2.0)
	_kiler_huzme.mesh = bm
	_kiler_huzme.material_override = m
	_kiler_huzme.position = o + Vector3(0, H * 0.5, 0)
	_kiler_huzme.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_kiler_huzme.visible = false
	_kiler_huzme.name = "KilerHuzmesi"
	add_child(_kiler_huzme)


## Kilerin sıvası: malanın dalgası, alttan yürüyen nem, kılcal çatlak, bir iki gerçek dökülme (tuğlası görünür) ve ışığın ulaşmadığı
## köşelerin loşluğu. Hazır sıva deseni 2 m'de bir aynı kahverengi lekeyi damga gibi yineliyordu.
var _kiler_siva_mat: ShaderMaterial

func _kiler_siva(o: Vector3, hw: float, H: float) -> ShaderMaterial:
	if _kiler_siva_mat:
		return _kiler_siva_mat
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform sampler2D gur : filter_linear_mipmap, repeat_enable;
uniform vec3 oda;
uniform float yari;
uniform float boy;
varying vec3 wp;
varying vec3 wn;
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - oda;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	bool yanda = abs(wn.x) > abs(wn.z);
	float u = yanda ? wp.z : wp.x;
	vec2 p = vec2(u, wp.y);
	vec2 of = vec2(yanda ? 3.7 : 0.4, 0.0) + 5.3 * step(0.0, wn.x + wn.z);
	vec4 b = texture(gur, p / 5.7 + of);
	vec4 k = texture(gur, vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8) / 1.55 + of);
	vec4 i = texture(gur, vec2(p.x * 0.9 + p.y * 0.43, p.y * 0.9 - p.x * 0.43) / 0.37 + of);
	vec3 c = vec3(0.475, 0.385, 0.255) * (0.72 + 0.50 * b.g) * (0.86 + 0.26 * k.r) * (0.94 + 0.12 * i.g);
	c *= mix(vec3(1.05, 1.0, 0.91), vec3(0.96, 1.0, 1.05), smoothstep(0.35, 0.65, k.g * 0.5 + b.r * 0.5));
	// mala izi: yatık, geniş yaylar
	c *= 0.95 + 0.10 * texture(gur, vec2(p.x / 2.3 + 0.35 * sin(p.y * 3.0), p.y / 0.55) + of).b;
	// alttan yürüyen nem: eğri büğrü ön, üst kıyısında tuz çiçeği
	float on = 0.62 + 0.55 * (b.r - 0.5) * 2.0 * 0.6 + 0.16 * (k.b - 0.5);
	float nem = smoothstep(on + 0.10, on - 0.16, wp.y);
	c = mix(c, c * vec3(0.56, 0.52, 0.45), nem);
	c = mix(c, vec3(0.56, 0.52, 0.44), 0.34 * smoothstep(0.09, 0.0, abs(wp.y - on - 0.02)) * smoothstep(0.42, 0.66, i.r * 0.5 + k.g * 0.5));
	// kılcal çatlak
	float cg = texture(gur, vec2(p.x / 1.9, p.y / 4.6) + of * 1.7).g;
	c *= 1.0 - 0.42 * (1.0 - smoothstep(0.002, 0.007 + fwidth(cg), abs(cg - 0.5))) * smoothstep(0.52, 0.64, k.b);
	// dökülme: iri ve az; altından tuğla sırası
	float ds = b.b * 0.86 + k.r * 0.14;
	float dok = smoothstep(0.655, 0.665, ds);
	vec2 t = vec2(p.x / 0.27, p.y / 0.078);
	t.x += 0.5 * mod(floor(t.y), 2.0);
	vec2 f = abs(fract(t) - 0.5);
	float harc = max(smoothstep(0.36, 0.41, f.y), smoothstep(0.455, 0.475, f.x));
	vec3 tug = mix(vec3(0.30, 0.125, 0.07) * (0.8 + 0.4 * h(floor(t))), vec3(0.36, 0.30, 0.21), harc) * (0.8 + 0.4 * i.r);
	c = mix(c, tug, dok);
	c *= 1.0 - 0.45 * smoothstep(0.635, 0.655, ds) * (1.0 - smoothstep(0.665, 0.70, ds));
	// ışığın girmediği köşeler, tavan altı, döşeme dibi ve odanın dibi
	float kose = mix(0.42, 1.0, smoothstep(0.0, 0.85, yari - abs(u)));
	float tv = mix(0.45, 1.0, smoothstep(0.0, 0.75, boy - wp.y));
	float dp = mix(0.6, 1.0, smoothstep(0.0, 0.4, wp.y));
	c *= kose * tv * dp * mix(0.66, 1.0, smoothstep(-yari, yari * 0.7, wp.z));
	ALBEDO = c;
	ROUGHNESS = mix(0.95, 0.72, nem);
	SPECULAR = 0.15;
}
"""
	_kiler_siva_mat = ShaderMaterial.new()
	_kiler_siva_mat.shader = sh
	_kiler_siva_mat.set_shader_parameter("gur", load("res://assets/textures/zemin_gurultu.png"))
	_kiler_siva_mat.set_shader_parameter("oda", o)
	_kiler_siva_mat.set_shader_parameter("yari", hw)
	_kiler_siva_mat.set_shader_parameter("boy", H)
	return _kiler_siva_mat


## Kuyunun çevresi: bileziği saran, su damlayınca çürümesin diye konmuş yassı taşlar (tahta döşeme kuyunun ağzında birden bitiyordu)
func _kuyu_dosemesi(o: Vector3) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4433
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ucgen := func(a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
		if (b - a).cross(c - a).dot(n) > 0.0:      # Godot'ta ön yüz saat yönünde
			var q := b
			b = c
			c = q
		for v: Vector3 in [a, b, c]:
			st.set_normal(n)
			st.add_vertex(o + v)
	var a0 := 0.0
	while a0 < TAU - 0.12:
		var gen := minf(r.randf_range(0.26, 0.42), TAU - a0)
		var dis := r.randf_range(1.2, 1.36)
		var y := r.randf_range(0.016, 0.026)
		var ton := Color("7d7363").darkened(r.randf() * 0.3)
		var islak := 0.42 * smoothstep(0.2, 0.9, sin(a0 * 1.5 + 0.7))
		var yz := func(a: float, rr: float, yy: float) -> Vector3: return Vector3(sin(a) * rr, yy, cos(a) * rr)
		const P := 5
		for k in P:
			var u0 := lerpf(a0 + 0.014, a0 + gen - 0.014, float(k) / P)
			var u1 := lerpf(a0 + 0.014, a0 + gen - 0.014, float(k + 1) / P)
			var d0 := dis - 0.05 * pow(absf(float(k) / P * 2.0 - 1.0), 3.0)      # köşeleri yuvarlak
			var d1 := dis - 0.05 * pow(absf(float(k + 1) / P * 2.0 - 1.0), 3.0)
			st.set_color(ton.darkened(islak))
			ucgen.call(yz.call(u0, 0.93, y), yz.call(u1, 0.93, y), yz.call(u1, d1, y), Vector3.UP)
			ucgen.call(yz.call(u0, 0.93, y), yz.call(u1, d1, y), yz.call(u0, d0, y), Vector3.UP)
			var n := (yz.call((u0 + u1) * 0.5, 1.0, 0.6) as Vector3).normalized()
			st.set_color(ton.darkened(0.3))
			ucgen.call(yz.call(u0, d0, y), yz.call(u1, d1, y), yz.call(u1, d1 + 0.014, -0.02), n)
			ucgen.call(yz.call(u0, d0, y), yz.call(u1, d1 + 0.014, -0.02), yz.call(u0, d0 + 0.014, -0.02), n)
		a0 += gen
	# taşların arası: koyu, nemli toprak
	for k in 48:
		st.set_color(Color("2c261f"))
		var u0 := TAU * k / 48.0
		var u1 := TAU * (k + 1) / 48.0
		ucgen.call(Vector3(sin(u0) * 0.9, 0.007, cos(u0) * 0.9), Vector3(sin(u1) * 0.9, 0.007, cos(u1) * 0.9), Vector3(sin(u1) * 1.2, 0.007, cos(u1) * 1.2), Vector3.UP)
		ucgen.call(Vector3(sin(u0) * 0.9, 0.007, cos(u0) * 0.9), Vector3(sin(u1) * 1.2, 0.007, cos(u1) * 1.2), Vector3(sin(u0) * 1.2, 0.007, cos(u0) * 1.2), Vector3.UP)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.62
	m.metallic_specular = 0.3
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.name = "KuyuDosemesi"
	add_child(mi)


## Kuyu bileziği (dokusuz gri simitti): tek parça oyma taş; altta ve üstte silme, kırık kenarlar, ağzın içinde ipin yüzyıllarca
## açtığı oluklar. İçi örme taşla aşağı iner ve karanlıkta kaybolur; karanlık yalnız yukarıdan bakınca görünür (tırmanan aşağıdan görmez).
func _bilezik(o: Vector3) -> void:
	var pr := [[0.98, -0.12], [0.985, 0.05], [0.965, 0.075], [0.935, 0.085], [0.93, 0.2], [0.935, 0.262], [0.968, 0.285], [0.985, 0.32], [0.972, 0.358], [0.93, 0.376], [0.86, 0.38], [0.78, 0.381],
		[0.715, 0.372], [0.676, 0.345], [0.657, 0.3], [0.653, 0.16], [0.652, 0.0], [0.652, -0.3], [0.65, -0.7], [0.648, -1.2]]
	var oluk := [[0.5, 0.05, 0.05], [0.72, 0.035, 0.04], [2.3, 0.045, 0.045], [3.65, 0.055, 0.055], [3.9, 0.03, 0.035], [5.3, 0.04, 0.045]]      # [açı, derinlik, yarı en]
	var nz := FastNoiseLite.new()
	nz.seed = 4431
	nz.frequency = 2.6
	const SEG := 120
	var ps: Array = []
	var ol: Array = []
	for q: Array in pr:
		var ha := PackedVector3Array()
		var ho := PackedFloat32Array()
		for k in SEG + 1:
			var a := TAU * (k % SEG) / SEG
			var rr: float = q[0]
			var yy: float = q[1]
			var g := 0.0
			for l: Array in oluk:
				var f := angle_difference(a, l[0]) / float(l[2])
				g += float(l[1]) * exp(-f * f)
			var ic := smoothstep(0.86, 0.7, rr) * smoothstep(-0.1, 0.3, yy)
			rr += g * ic
			yy -= g * 0.55 * smoothstep(0.93, 0.7, rr - g * ic) * step_y(yy)
			var nn := nz.get_noise_3d(sin(a) * rr, yy * 1.5, cos(a) * rr)
			var kirik := maxf(0.0, nz.get_noise_3d(sin(a) * 1.7 + 9.0, yy, cos(a) * 1.7) - 0.22) * smoothstep(0.25, 0.33, yy) * smoothstep(0.8, 0.95, rr)
			rr += nn * 0.008 * smoothstep(-0.3, 0.1, yy) - kirik * 0.11
			yy += nn * 0.006 * smoothstep(0.2, 0.36, yy) - kirik * 0.05
			ha.append(Vector3(sin(a) * rr, yy, cos(a) * rr))
			ho.append(clampf(g * ic * 18.0, 0.0, 1.0))
		ps.append(ha)
		ol.append(ho)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pr.size():
		for k in SEG + 1:
			var da: Vector3 = ps[i][(k + 1) % SEG] - ps[i][(k + SEG - 1) % SEG]
			var dt: Vector3 = ps[mini(i + 1, pr.size() - 1)][k] - ps[maxi(i - 1, 0)][k]
			st.set_normal(da.cross(dt).normalized())
			st.set_color(Color(ol[i][k], 1.0 if float(pr[i][0]) < 0.66 else 0.0, 0))
			st.set_uv(Vector2(float(k) / SEG, 0))
			st.add_vertex(ps[i][k])
	for i in pr.size() - 1:
		for k in SEG:
			var q := i * (SEG + 1) + k
			for t: int in [q, q + SEG + 1, q + 1, q + 1, q + SEG + 1, q + SEG + 2]:
				st.add_index(t)
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
varying vec3 lp;
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n3(vec3 p) { vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z); }
void vertex() { lp = VERTEX; }
void fragment() {
	float iri = n3(lp * 5.0) * 0.6 + n3(lp * 11.0) * 0.4;
	float ince = n3(lp * 46.0) * 0.55 + n3(lp * 95.0) * 0.45;
	vec3 tas = mix(vec3(0.40, 0.355, 0.285), vec3(0.60, 0.545, 0.45), smoothstep(0.25, 0.75, iri));
	tas *= 0.74 + 0.42 * ince;
	// murç izleri (dış yüz), damar, kir
	float a = UV.x * 6.28318;
	float iz = smoothstep(0.62, 0.9, n3(vec3(a * 26.0 + lp.y * 34.0, lp.y * 7.0, 2.0)));
	tas *= 1.0 - 0.2 * iz * smoothstep(0.36, 0.28, lp.y);
	float damar = smoothstep(0.045, 0.0, abs(n3(lp * 3.1 + 7.0) - 0.5));
	tas = mix(tas, vec3(0.30, 0.26, 0.21), damar * 0.45);
	tas = mix(tas, tas * vec3(0.55, 0.52, 0.45), smoothstep(0.14, -0.02, lp.y + 0.07 * iri) * 0.75);
	// ipin parlattığı oluk
	tas = mix(tas, vec3(0.27, 0.235, 0.185), COLOR.r * 0.72);
	// içi: örme taş, aşağı indikçe nemli ve karanlık
	float sira = lp.y / 0.23 + 0.13 * n3(vec3(a * 2.0, 1.0, 4.0));
	float yan = a * 0.65 / 0.37 + mod(floor(sira), 2.0) * 0.5 + h(vec3(floor(sira), 3.0, 1.0));
	vec2 f = vec2(fract(yan), fract(sira));
	float kenar = min(min(f.x, 1.0 - f.x) * 1.6, min(f.y, 1.0 - f.y));
	float derz = smoothstep(0.0, 0.10, kenar + 0.05 * (ince - 0.5));
	vec3 orgu = tas * (0.68 + 0.36 * h(vec3(floor(yan), floor(sira), 5.0))) * mix(0.5, 1.0, derz);
	float ic = COLOR.g * smoothstep(0.05, -0.02, lp.y);
	vec3 col = mix(tas, orgu, ic);
	col = mix(col, vec3(0.13, 0.17, 0.09), COLOR.g * smoothstep(0.5, 0.8, n3(lp * 6.0 + 3.0)) * smoothstep(0.25, -0.35, lp.y) * 0.6);
	float dip = smoothstep(-0.95, 0.22, lp.y);
	col *= mix(1.0, dip * dip, COLOR.g);
	ALBEDO = col;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(n3(lp * 40.0) - 0.5, n3(lp * 40.0 + 9.0) - 0.5, n3(lp * 40.0 + 17.0) - 0.5, 0.0)).xyz * 0.38);
	ROUGHNESS = 0.92 - 0.25 * COLOR.r;
	SPECULAR = 0.18;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.position = o
	mi.name = "KuyuBilezigi"
	add_child(mi)
	var kd := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(1.4, 1.4)
	kd.mesh = pl
	var ks := Shader.new()
	ks.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
void fragment() {
	if (CAMERA_POSITION_WORLD.y < NODE_POSITION_WORLD.y + 0.12 || length(UV - 0.5) > 0.47) { discard; }
	ALBEDO = vec3(0.010, 0.009, 0.008);
}
"""
	var km := ShaderMaterial.new()
	km.shader = ks
	kd.material_override = km
	kd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kd.position = o - Vector3(0, 1.0, 0)
	kd.name = "KuyuKaranligi"
	add_child(kd)


static func step_y(y: float) -> float:
	return smoothstep(0.25, 0.36, y)


## Kilerin işçiliği (düz renk kutular, on kenarlı parlak vazolardı): damarlı kalas döşeme, dikme, kiriş, raf ve kapı kanadı; sıvalı
## duvar, altta nemli bant; bez kapaklı sırlı turşu küpleri; asılı sarımsak ve soğan hevenkleri; çuvallar, çemberli fıçı
func _kiler_esya(c: Vector3, y0: float, W: float, H: float, hole: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4421
	var hw := W * 0.5
	var ag := Color("7a5a3c")
	var kl: Array = []
	var nx := 18
	for k in nx:      # döşeme: ortada kuyunun ağzı
		var x := c.x - hw + (k + 0.5) * W / nx
		var en := W / nx - 0.008
		var ton := ag.darkened(r.randf() * 0.26)
		if absf(x - c.x) < hole + en * 0.5:      # yarısı ağza giren kalas kuyunun içinde havada duruyordu
			for sz: float in [-1.0, 1.0]:
				kl.append([Vector3(en, 0.12, hw - hole), Vector3(x, y0 - 0.06, c.z + sz * (hw + hole) * 0.5), ton.darkened(0.06 * float(sz > 0.0))])
		else:
			var b := r.randf_range(0.8, W - 0.8)
			kl.append([Vector3(en, 0.12, b - 0.006), Vector3(x, y0 - 0.06, c.z - hw + b * 0.5), ton])
			kl.append([Vector3(en, 0.12, W - b - 0.006), Vector3(x, y0 - 0.06, c.z - hw + b + (W - b) * 0.5), ton.darkened(0.08)])
	for k in 4:      # kuyunun yere indirilmiş kapağı
		kl.append([Vector3(0.17, 0.035, 0.7), Vector3(c.x + 1.0 + k * 0.176, y0 + 0.02, c.z - 0.75), ag.darkened(0.12 + r.randf() * 0.1)])
	for sz: float in [-0.22, 0.22]:
		kl.append([Vector3(0.68, 0.03, 0.08), Vector3(c.x + 1.26, y0 + 0.05, c.z - 0.75 + sz), ag.darkened(0.25)])
	for pp: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, 0.0), Vector2(1, 0.0)]:
		kl.append([Vector3(0.15, H, 0.15), Vector3(c.x + pp.x * (hw - 0.15), y0 + H * 0.5, c.z + pp.y * (hw - 0.15)), ag.darkened(0.34)])
	# kapı çerçevesi, eşik ve içeri açık kanat (beş tahta, iki kuşak)
	for sx: float in [-1.0, 1.0]:
		kl.append([Vector3(0.13, 2.04, 0.28), Vector3(c.x + sx * 0.56, y0 + 1.0, c.z + hw - 0.02), ag.darkened(0.3)])
	kl.append([Vector3(1.28, 0.14, 0.28), Vector3(c.x, y0 + 2.07, c.z + hw - 0.02), ag.darkened(0.3)])
	kl.append([Vector3(1.1, 0.06, 0.32), Vector3(c.x, y0 + 0.02, c.z + hw - 0.02), ag.darkened(0.2)])
	for k in 5:
		kl.append([Vector3(0.186, 1.93, 0.045), Vector3(c.x + 0.72 + k * 0.19, y0 + 1.0, c.z + hw - 0.2), ag.darkened(0.04 + r.randf() * 0.14)])
	for y: float in [0.35, 1.62]:      # kanat duvara dayanana dek açık: dik dururken kuyu bileziğine değip kapının yolunu kapatıyordu
		kl.append([Vector3(0.9, 0.13, 0.035), Vector3(c.x + 1.1, y0 + y, c.z + hw - 0.24), ag.darkened(0.28)])
	# tavan tahtaları ve kirişler
	for k in 12:
		kl.append([Vector3(0.296, 0.06, W + 0.1), Vector3(c.x - hw + (k + 0.5) * 0.3, y0 + H + 0.03, c.z), ag.darkened(0.3 + r.randf() * 0.12)])
	for dz: float in [-1.2, -0.4, 0.4, 1.2]:
		kl.append([Vector3(W, 0.17, 0.16), Vector3(c.x, y0 + H - 0.085, c.z + dz), ag.darkened(0.42)])
	# batı duvarında iki raf: ikişer tahta, dikmeler, payandalar
	var rx := c.x - hw + 0.32
	for yy: float in [0.75, 1.5]:
		for m in 2:
			kl.append([Vector3(0.2, 0.04, 2.7), Vector3(rx - 0.1 + m * 0.206, y0 + yy, c.z - 0.25), ag.lightened(0.04 - 0.08 * m)])
		for zz: float in [-1.45, -0.25, 0.95]:
			kl.append([Vector3(0.38, 0.06, 0.05), Vector3(rx, y0 + yy - 0.05, c.z + zz), ag.darkened(0.25)])
			kl.append([Vector3(0.055, 0.75 if yy < 1.0 else 0.7, 0.055), Vector3(rx + 0.17, y0 + yy - 0.38, c.z + zz), ag.darkened(0.2)])
	Mutfak.kalaslar(self, kl)
	# Duvarlar: sıva; altta nemden koyulaşmış, hafif taşan bant
	for spec: Array in [
			[Vector3(c.x, 0, c.z - hw), Vector3(W, 0, 0.2)], [Vector3(c.x - hw, 0, c.z), Vector3(0.2, 0, W)], [Vector3(c.x + hw, 0, c.z), Vector3(0.2, 0, W)],
			[Vector3(c.x - (hw + 0.5) * 0.5, 0, c.z + hw), Vector3(hw - 0.5, 0, 0.2)], [Vector3(c.x + (hw + 0.5) * 0.5, 0, c.z + hw), Vector3(hw - 0.5, 0, 0.2)]]:
		var pc: Vector3 = spec[0]
		var sz: Vector3 = spec[1]
		Props.box(self, Vector3(sz.x, H, sz.z), Vector3(pc.x, y0 + H * 0.5, pc.z), Color.WHITE).material_override = _kiler_siva(Vector3(c.x, y0, c.z), hw, H)
		Props.set_pattern(Props.box(self, Vector3(sz.x + 0.03, 0.42, sz.z + 0.03), Vector3(pc.x, y0 + 0.21, pc.z), Color.WHITE), Color("7a6c56"), "ashlar")
	Props.box(self, Vector3(1.0, H - 2.1, 0.2), Vector3(c.x, y0 + 2.1 + (H - 2.1) * 0.5, c.z + hw), Color.WHITE).material_override = _kiler_siva(Vector3(c.x, y0, c.z), hw, H)
	# Turşu küpleri: dipte çıplak pişmiş toprak, üstte akıtma sır; ağızda iple bağlı bez
	var sir := [Color("8a4e28"), Color("56683c"), Color("a8763c"), Color("6e3a22"), Color("94804c")]
	var kb := Mutfak.Boya.new()
	var bz := Mutfak.Boya.new()
	# İki rafta aynı dört küp aynı sırayla duruyordu: boy, renk, aralık ayrı; aralarda sepet, testi, çömlek, kâse
	var dizi := [[0, -1.34, 1.1, 0, 1.0], [0, -0.86, 0.9, 3, 1.1], [0, 0.14, 0.62, 2, 1.0], [0, 0.4, 0.7, 4, 0.9], [1, -1.02, 0.8, 1, 1.2], [1, -0.42, 1.12, 4, 0.92], [1, -0.02, 0.74, 0, 1.0]]      # [raf, z, boy, sır, incelik]
	for e: Array in [["esya_sepet", 0, -0.36, Vector3(0.36, 0.26, 0.36), 20.0], ["esya_testi", 0, 0.83, Vector3(0.25, 0.38, 0.25), 200.0], ["esya_testi", 1, -1.4, Vector3(0.23, 0.35, 0.23), 70.0],
			["esya_sepet", 1, 0.42, Vector3(0.32, 0.22, 0.32), 75.0], ["esya_toprak_comlek", 1, 0.84, Vector3(0.24, 0.24, 0.24), 140.0]]:
		Mutfak.esya(self, e[0], Vector3(rx, y0 + (0.77 if int(e[1]) == 0 else 1.52), c.z + float(e[2])), e[3], e[4])
	for k in dizi.size():
		var dz: Array = dizi[k]
		var o: float = dz[2]
		var xf := Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(o, o * float(dz[4]), o)), Vector3(rx + r.randf_range(-0.04, 0.02), y0 + (0.77 if int(dz[0]) == 0 else 1.52), c.z + float(dz[1])))
		var renk: Color = (sir[dz[3]] as Color).lerp(Color("7a5a40"), 0.25)
		var karin := 0.0 if k % 3 != 1 else 0.022
		kb.torna(xf, [Vector2(0, 0), Vector2(0.078, 0), Vector2(0.088, 0.008), Vector2(0.108, 0.05), Vector2(0.132 + karin, 0.1), Vector2(0.148 + karin, 0.15), Vector2(0.154 + karin, 0.2), Vector2(0.148 + karin, 0.245), Vector2(0.13 + karin * 0.5, 0.285), Vector2(0.105, 0.315),
			Vector2(0.09, 0.335), Vector2(0.084, 0.355), Vector2(0.092, 0.37), Vector2(0.095, 0.38)], func(t: float, a: float, g: float) -> Color:
			var akma := smoothstep(0.34, 0.4, t + 0.05 * sin(a * 3.0 + k) + 0.035 * sin(a * 7.0 + k * 2.0))
			return Color("a4683f").darkened(0.12 + g * 0.3).lerp(renk.lightened(clampf(g * 0.35 + 0.1 * smoothstep(0.7, 0.9, t), 0.0, 0.3)), akma), 28)
		bz.torna(xf, [Vector2(0.122, 0.318), Vector2(0.114, 0.333), Vector2(0.1, 0.35), Vector2(0.098, 0.362), Vector2(0.103, 0.374), Vector2(0.1, 0.388), Vector2(0.075, 0.398), Vector2(0.03, 0.402), Vector2(0.0, 0.401)],
			func(t: float, a: float, g: float) -> Color:
			var ip := smoothstep(0.07, 0.03, absf(t - 0.36))
			return Color("cdbf9f").darkened(clampf(0.14 + 0.14 * sin(a * 11.0 + k) * (1.0 - t) - g * 0.3, 0.0, 0.4)).lerp(Color("7c6238"), ip), 28, 0.05, 9)
	var kmi := kb.kur(self, "TursuKupleri")
	var gm := (Mutfak.Boya.erzak_mat()).duplicate() as StandardMaterial3D
	gm.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	gm.roughness = 0.8      # 0,34 plastik gibi parlıyordu
	gm.metallic_specular = 0.16
	kmi.material_override = gm
	# Kirişe asılı hevenkler: örgü sap çevresinde sarmal dizilmiş başlar
	for k in 5:
		var px := c.x - 0.95 + k * 0.5
		var sar := k % 2 == 0
		var tepe := y0 + H - 0.17
		var ip := 0.24 + 0.09 * (k % 3)
		bz.torna(Transform3D(Basis.IDENTITY, Vector3(px, tepe - ip, c.z - 1.2)), [Vector2(0.009, 0), Vector2(0.009, ip + 0.02)], func(_t: float, _a: float, g: float) -> Color: return Color("8a7450").darkened(0.2 + g * 0.4), 6)
		var adet := 21 if sar else 15
		for b in adet:
			var t := float(b) / (adet - 1)
			var yy := tepe - ip - 0.03 - t * 0.66
			bz.torna(Transform3D(Basis.from_euler(Vector3(0.35 * sin(b * 2.1), 0, 0.35 * cos(b * 2.1))), Vector3(px, yy - 0.03, c.z - 1.2)), [Vector2(0.013, 0), Vector2(0.017, 0.035), Vector2(0.012, 0.07)], func(_t: float, a: float, g: float) -> Color: return Color("ab9562").darkened(clampf(0.15 + 0.2 * sin(a * 4.0) + g * 0.4, 0.0, 0.5)), 7)
			var a := b * 2.4 + k
			var rr := (0.033 if sar else 0.044) * (0.75 + 0.35 * sin(t * PI))      # başlar iç içe giriyordu
			var yer := Vector3(px + sin(a) * rr, yy - 0.05, c.z - 1.2 + cos(a) * rr)
			var eg := Basis(Vector3(cos(a), 0, -sin(a)), 0.75)
			var o := r.randf_range(0.85, 1.12)
			if sar:
				bz.torna(Transform3D(eg.scaled(Vector3.ONE * o), yer), [Vector2(0, 0.002), Vector2(0.012, 0), Vector2(0.026, 0.008), Vector2(0.031, 0.02), Vector2(0.027, 0.034), Vector2(0.014, 0.046), Vector2(0.007, 0.056), Vector2(0.005, 0.07)],
					# diş diş, kâğıt kabuklu; mor damarlı, dibi köklü ve kirli
					func(t2: float, a2: float, g: float) -> Color: return Color("cfc3a8").lerp(Color("8f6b74"), clampf(0.38 * sin(a2 * 11.0 + b) + g * 0.8, 0.0, 0.6)).darkened(clampf(0.5 * smoothstep(0.22, 0.0, t2) + 0.2 * smoothstep(0.72, 1.0, t2) + 0.14 * sin(a2 * 7.0), 0.0, 0.6)), 22, 0.05, 7)
			else:
				bz.torna(Transform3D(eg.scaled(Vector3.ONE * o), yer), [Vector2(0, 0), Vector2(0.012, 0.002), Vector2(0.034, 0.012), Vector2(0.045, 0.03), Vector2(0.043, 0.048), Vector2(0.029, 0.064), Vector2(0.012, 0.076), Vector2(0.006, 0.09)],
					# her baş ayrı tonda; dikine lifli kuru kabuk, yer yer soyulmuş, dibi ve sapı kara
					func(t2: float, a2: float, g: float) -> Color: return (Color("6e3a18") if b % 4 == 0 else (Color("7d5226") if b % 3 == 0 else Color("85491f"))).lerp(Color("a8763f"), clampf(0.35 + 0.4 * sin(a2 * 13.0 + b) + g * 1.2, 0.0, 0.85)).darkened(clampf(0.4 * smoothstep(0.18, 0.0, t2) + 0.35 * smoothstep(0.66, 0.95, t2), 0.0, 0.5)), 26, 0.03)
	bz.kur(self, "KilerErzak")
	var d := Dressing.new(4422)
	for k in 3:
		d.at(Vector3(c.x - 0.35 + k * 0.58, y0, c.z - hw + 0.42), k * 1.3)
		d.sack(Vector3.ZERO)
	d.build(self)
	var f := MeshInstance3D.new()
	f.mesh = Props.fici_ag(0.34, 0.9, Color("6a4626"))
	f.material_override = Props.fici_mat()
	f.position = Vector3(c.x - hw + 0.52, y0 + 0.45, c.z + hw - 0.56)
	f.name = "KilerFicisi"
	add_child(f)


## Kilerin ışıkları (tırmanışta yanar; ışık bütçesi: öbür evrelerde kapalı). door: kapıdan gelen gün ışığı (yalnız
## kilere çıkınca; bacada tırmanırken kilerin genel ışığı yeter)
func cellar_on(on: bool, door := true) -> void:
	if _exit_shaft_mat:
		_exit_shaft_mat.set_shader_parameter("fill", 0.55 if on else 0.0)
	if cellar_light:
		cellar_light.visible = on
	if _cellar_door_light:
		_cellar_door_light.visible = on and door
	if _cellar_glow.size() > 2:
		_cellar_glow[1].visible = on
		_cellar_glow[2].visible = on and door
	if _kiler_gunes:
		_kiler_gunes.visible = on and door
		_kiler_huzme.visible = on and door


## Kilerin kuyusundaki ip merdiven ile demir basamakları tırmanılır yapan ortak Ladder (ahşapsız); boy: dipten kaç metre
func kuyu_merdiveni(boy: float) -> Ladder:
	var m := Ladder.new(boy, 0.0, Color.WHITE, BASAMAK_ARA)
	m.agacsiz = true
	m.hiz = 0.5
	m.name = "KuyuMerdiveni"
	m.position = Vector3(exit_well.x, MERDIVEN_DIP, exit_well.z - 0.42)
	add_child(m)
	return m


## İp merdiveni salar: tepesinden aşağı uzanır (secs sn; 0: hemen)
func ladder_down(secs: float) -> void:
	if _rope_ladder == null:
		return
	_rope_ladder.visible = true
	if secs <= 0.0:
		_rope_ladder.scale = Vector3.ONE
		return
	_rope_ladder.scale = Vector3(1, 0.05, 1)
	var tw := _rope_ladder.create_tween()
	tw.tween_property(_rope_ladder, "scale:y", 1.0, secs).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Kuyu ağzının ışığı (yalnız iniş ve karanlık anında gerekir)
func well_mouth_light(on: bool) -> void:
	var l := get_node_or_null("WellMouthLight") as OmniLight3D
	if l:
		l.visible = on


## Bir kuyunun huzmesini gizle/göster (iniş: kamera huzmenin içinden aşağı bakarken kart yatay bir çubuk gibi görünür)
func beam_visible(well: Vector2i, on: bool) -> void:
	for b: Dictionary in beams:
		if b["well"] == well:
			(b["beam"] as Node3D).visible = on
			(b["dust"] as Node3D).visible = on


## Kayığın çarpacağı ek engel (su düzleminde a–b kapsülü, r yarıçap)
func add_obstacle(a: Vector3, b: Vector3, r: float) -> void:
	obstacles.append({"a": Vector3(a.x, 0, a.z), "b": Vector3(b.x, 0, b.z), "r": r})


## Toz zerresi malzemesi (sarsıntı tozları da bunu kullanır: yumuşak, yuvarlak, kameranın dibinde görünmez)
func dust_material() -> StandardMaterial3D:
	return _dust_mat


var _debris_mat: ShaderMaterial


## Çöken tonozun parçaları için tuğla malzemesi (düz renkli kutu güneşte "turuncu levha" gibi okunuyordu: denetim 2, D7)
func brick_mat() -> ShaderMaterial:
	if _debris_mat == null:
		_debris_mat = _brick_shader(false, false)
	return _debris_mat


func marble_mat(col: Color) -> ShaderMaterial:
	return _marble_single(col)


## Tonoz yarığı: top tonozun bir gözünü deler; gökyüzü parlak bir yama olarak görünür, kenarında kırık tuğla, yarıktan
## suya inen geniş gün ışığı kartı ve içinde toz. Dönen sözlük: {"pos", "card", "sky", "dust"} (parlaklığı bölüm sürer).
func breach(bx: int, bz: int) -> Dictionary:
	var c := bay(bx, bz)
	var crown := IMPOST_Y + VAULT_H
	var sky := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 1.25
	dm.bottom_radius = 1.25
	dm.height = 0.02
	dm.radial_segments = 14
	sky.mesh = dm
	sky.position = Vector3(c.x, crown - 0.12, c.z)
	sky.material_override = Props.mat(Color("fff4dc"), 5.0, false, "", false)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = bx * 31 + bz
	for k in 14:
		var a := TAU * k / 14.0
		st.set_color(Color("6a3a24").lerp(Color("a89070"), rng.randf() * 0.5))
		_box(st, Vector3(c.x + sin(a) * 1.3, crown - 0.3 - rng.randf() * 0.3, c.z + cos(a) * 1.3),
			Vector3(rng.randf_range(0.3, 0.6), rng.randf_range(0.15, 0.4), rng.randf_range(0.2, 0.45)))
	st.generate_normals()
	var rim := MeshInstance3D.new()
	rim.mesh = st.commit()
	var rm := StandardMaterial3D.new()
	rm.vertex_color_use_as_albedo = true
	rm.roughness = 0.95
	rim.material_override = rm
	add_child(rim)
	var card := MeshInstance3D.new()
	var bq := QuadMesh.new()
	bq.size = Vector2(5.2, crown - WATER_Y)
	card.mesh = bq
	card.position = Vector3(c.x, (crown + WATER_Y) * 0.5, c.z)
	var cm := _beam_card_mat().duplicate() as StandardMaterial3D
	cm.albedo_color = Color(1.0, 0.94, 0.8, 0.0)
	card.material_override = cm
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(card)
	var dust := CPUParticles3D.new()
	dust.amount = 90
	dust.lifetime = 6.0
	dust.preprocess = 2.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(1.2, (crown - WATER_Y) * 0.45, 1.2)
	dust.visibility_aabb = AABB(Vector3(-3, -6, -3), Vector3(6, 12, 6))
	dust.direction = Vector3(0, -1, 0)
	dust.spread = 40.0
	dust.gravity = Vector3(0, -0.15, 0)
	dust.initial_velocity_min = 0.05
	dust.initial_velocity_max = 0.3
	dust.scale_amount_min = 1.0
	dust.scale_amount_max = 2.2
	var qd := QuadMesh.new()
	qd.size = Vector2(0.03, 0.03)
	qd.material = _dust_mat
	dust.mesh = qd
	dust.position = Vector3(c.x, (crown + WATER_Y) * 0.5, c.z)
	add_child(dust)
	return {"pos": Vector3(c.x, WATER_Y, c.z), "card": card, "sky": sky, "dust": dust}


var _beam_card: StandardMaterial3D


func _beam_card_mat() -> StandardMaterial3D:
	if _beam_card:
		return _beam_card
	# Aşağı doğru açılan, kenarı eriyen, içinde ince ışık telleri olan huzme (dört noktalı düz geçiş "aydınlık sütun" gibiydi)
	var im := Image.create(96, 64, true, Image.FORMAT_RGBA8)
	for y in 64:
		var t := y / 63.0
		var yari := lerpf(0.36, 0.66, t)
		var boy := smoothstep(0.0, 0.05, t) * lerpf(1.0, 0.62, t) * (1.0 - 0.75 * smoothstep(0.9, 1.0, t))
		for x in 96:
			var u := (x - 47.5) / 48.0
			var q := u / yari
			var ac := q * 3.0
			var tel := 0.74 + 0.13 * sin(ac * 5.1 + 0.8) + 0.09 * sin(ac * 11.7 + 2.1) + 0.06 * sin(ac * 23.0)
			var a := (0.62 * exp(-q * q * 3.4) + 0.38 * exp(-q * q * 1.5)) * (1.0 - smoothstep(0.72, 1.0, absf(u))) * tel * boy
			im.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0.0, 1.0)))
	im.generate_mipmaps()
	var gt := ImageTexture.create_from_image(im)
	_beam_card = StandardMaterial3D.new()
	_beam_card.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_card.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_card.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beam_card.albedo_texture = gt
	_beam_card.albedo_color = Color(1.0, 0.9, 0.72, 0.5)
	_beam_card.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_beam_card.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam_card.disable_fog = true
	_beam_card.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	# Kamera huzmenin içindeyken (düşüş kuyusunun dibi) kart bütün ekranı toplamsal ışıkla kaplıyordu (açılış anı
	# ortalama 94/255, sütunlar beyaz sise gömülü): 2 m'den yakında görünmez, 6 m'den ötede tam
	_beam_card.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	_beam_card.distance_fade_min_distance = 2.0
	_beam_card.distance_fade_max_distance = 6.0
	return _beam_card


func _align_y(dir: Vector3) -> Basis:
	var y := dir.normalized()
	var x := y.cross(Vector3.FORWARD)
	if x.length() < 0.01:
		x = Vector3.RIGHT
	x = x.normalized()
	var z := x.cross(y).normalized()
	return Basis(x, y, z)


func _bucket(p: Vector3) -> Node3D:
	return kova(self, p)


## Kuyu kovası (kulpu tepede; ortası başlangıç noktası, dibi 15 cm altında). 44b: Eudokia'nın kovası da budur
static func kova(kok: Node3D, p: Vector3) -> Node3D:
	var b := Node3D.new()
	b.position = p
	kok.add_child(b)
	# İçi boş, on iki tahtalı kova (üstü kapak gibi doluydu); dibinde bir parmak su karanlığı
	var kb := Mutfak.Boya.new()
	kb.torna(Transform3D(Basis.IDENTITY, Vector3(0, -0.15, 0)), [Vector2(0, 0), Vector2(0.15, 0), Vector2(0.16, 0.006), Vector2(0.175, 0.15), Vector2(0.19, 0.296), Vector2(0.186, 0.3), Vector2(0.174, 0.3), Vector2(0.17, 0.294), Vector2(0.158, 0.15), Vector2(0.146, 0.05), Vector2(0.0, 0.05)],
		func(t: float, a: float, g: float) -> Color:
			var derz := smoothstep(0.05, 0.0, absf(fposmod(a * 12.0 / TAU, 1.0) - 0.5))
			return Color("7a5632").darkened(clampf(0.08 + 0.09 * sin(floorf(a * 12.0 / TAU + 0.5) * 2.7) + g * 0.25 + derz * 0.45 + smoothstep(0.66, 0.9, t) * 0.55, 0.0, 0.92)), 36)
	kb.kur(b, "Kova")
	Props.ring(b, 0.178, 0.194, Vector3(0, 0.1, 0), Color("4a4a4a"))      # çemberler kovayı sarar (dik duruyorlardı)
	Props.ring(b, 0.16, 0.176, Vector3(0, -0.08, 0), Color("4a4a4a"))
	var kulp: Array = []      # yarım daire demir kulp: ip tepesine bağlı
	for k in 8:
		var a0 := PI * k / 8.0
		var a1 := PI * (k + 1) / 8.0
		kulp.append([Vector3(cos(a0) * 0.188, 0.12 + sin(a0) * 0.135, 0), Vector3(cos(a1) * 0.188, 0.12 + sin(a1) * 0.135, 0), 0.007])
	Mutfak.direkler(b, kulp, Color("4a4a4a"), 3)
	return b


# ================================================================ Medusa başları ve tavus gözü sütunu

## Medusa başları: iki dev mermer blok, sütun kaidesi olarak kullanılmış (devşirme). Her bloğun bir yüzünden kabartma
## olarak ÇIKAN, bloğun yüksekliğini neredeyse dolduran kadın başı: dolgun yanaklar, kalın dudaklar, iri göz kapakları,
## geniş burun; başın çevresinde birbirine dolanan kalın yılan saçlar (birkaçının başı seçilir), kulak hizasında yılan
## düğümü, çenenin altında düğümlenen iki yılan. Baş ve blok TEK ağdır (çerçeve/panel yok): bloğun ön yüzü kabartmanın
## yükseklik alanıyla dışarı itilir; oyukların kiri köşe renginde (kandil yandan vurunca kabartma gölgeyle okunur).
## "side": baş yan yatık, "inv": baş aşağı. Ağlar bir kez kurulur (statik önbellek).
const MEDUSA_HALF := Vector3(0.81, 0.81, 0.6)     # bloğun yarı ölçüleri (1,62 × 1,62 × 1,2 m)
const MEDUSA_G := 128                               # kabartma ızgarası (baş koordinatları [-1, 1]²)
static var _medusa_shader: Shader
static var _medusa_relief: PackedFloat32Array
static var _medusa_dirt: PackedFloat32Array
static var _medusa_meshes := {}


func _medusa_mat() -> ShaderMaterial:
	if _medusa_shader == null:
		_medusa_shader = Shader.new()
		_medusa_shader.code = """
shader_type spatial;
varying vec3 lp;
varying vec3 wpos;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), u.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), u.x), u.y); }
void vertex() {
	lp = VERTEX;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Su yüzünden bakılan taş: dalgalanan yüzey görüntüyü hafifçe oynatır (derine indikçe çok)
	float der = clamp((2.2 - wpos.y) * 1.4, 0.0, 1.0);
	vec3 oy = vec3(sin(TIME * 1.15 + wpos.y * 6.5 + wpos.x * 2.6), 0.0, 0.6 * sin(TIME * 0.9 + wpos.y * 5.4 + wpos.z * 3.0)) * 0.013 * der;
	VERTEX += transpose(mat3(MODEL_MATRIX)) * oy;
}
void fragment() {
	// Köşe rengi: mermer tonu × oyuk kiri (CPU'da kabartmadan); üstüne aşınmış mermer bulutu ve ince damar
	vec2 q = vec2(lp.x + lp.z * 0.7, lp.y);
	float cloud = n2(q * 3.0) * 0.6 + n2(q * 9.0 + 4.0) * 0.4;
	float vein = 1.0 - smoothstep(0.0, 0.05, abs(n2(vec2(q.x * 2.0 + q.y * 1.3, q.y * 2.4)) - 0.5));
	vec3 col = COLOR.rgb * (0.9 + 0.2 * (cloud - 0.5));
	col = mix(col, col * 0.78, vein * 0.35);
	// Dünya yüksekliğine göre: alt kısım çamur ve yosun, eski su çizgilerinin lekesi (yatay bantlar)
	float wy = wpos.y;
	float mud = 1.0 - smoothstep(0.35, 1.05, wy + 0.25 * (n2(wpos.xz * 3.0 + lp.xy * 2.0) - 0.5));
	col = mix(col, vec3(0.16, 0.14, 0.09), mud * 0.8);
	float algae = smoothstep(0.62, 0.9, n2(lp.xy * 3.0 + lp.zx * 3.0 + 7.0)) * (1.0 - smoothstep(0.9, 1.5, wy));
	col = mix(col, vec3(0.15, 0.21, 0.12), algae * 0.45);
	float band = 1.0 - smoothstep(0.0, 0.035, abs(wy - 1.62 - 0.03 * sin(wpos.x * 4.0)));
	band += 0.6 * (1.0 - smoothstep(0.0, 0.025, abs(wy - 1.94 - 0.02 * sin(wpos.z * 5.0))));
	// Leke bandı yalnız yanlarda ve arkada belirgin (ön yüzde kabartmanın üstünden çatlak gibi geçiyordu)
	col = mix(col, col * vec3(0.7, 0.68, 0.58), clamp(band, 0.0, 1.0) * mix(0.6, 0.15, step(0.5, lp.z / 0.6)));
	// Dalgadan süzülen kandil ışığının ağı (yalnız ışık vurunca görünür); derinde su rengi
	if (wy < 2.2) {
		vec2 k = wpos.xz * 3.2 + vec2(wy * 2.1, wy * 1.3);
		float g1 = 1.0 - abs(n2(k + vec2(TIME * 0.35, TIME * 0.22)) * 2.0 - 1.0);
		float g2 = 1.0 - abs(n2(k * 1.7 - vec2(TIME * 0.28, -TIME * 0.31)) * 2.0 - 1.0);
		col *= 0.86 + 0.75 * pow(g1 * g2, 4.0);
		col = mix(col, col * vec3(0.66, 0.94, 0.84), clamp((2.2 - wy) * 0.9, 0.0, 0.8));
	}
	ALBEDO = col;
	ROUGHNESS = 0.78 - 0.2 * mud;
	SPECULAR = 0.28;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _medusa_shader
	return m


## Izgaraya damga: elips tümsek (toplanır)
static func _rl_add(g: PackedFloat32Array, c: Vector2, r: Vector2, amp: float, soft := false) -> PackedFloat32Array:
	var n := MEDUSA_G
	var i0 := clampi(int((c.x - r.x + 1.0) * 0.5 * n) - 1, 0, n - 1)
	var i1 := clampi(int((c.x + r.x + 1.0) * 0.5 * n) + 1, 0, n - 1)
	var j0 := clampi(int((c.y - r.y + 1.0) * 0.5 * n) - 1, 0, n - 1)
	var j1 := clampi(int((c.y + r.y + 1.0) * 0.5 * n) + 1, 0, n - 1)
	for j in range(j0, j1 + 1):
		var y := (j + 0.5) / n * 2.0 - 1.0
		for i in range(i0, i1 + 1):
			var x := (i + 0.5) / n * 2.0 - 1.0
			var dx := (x - c.x) / r.x
			var dy := (y - c.y) / r.y
			var d2 := dx * dx + dy * dy
			if d2 < 1.0:
				g[j * n + i] += amp * ((1.0 - d2) * (1.0 - d2) if soft else sqrt(1.0 - d2))
	return g


## Yılan gövdesi: eğri boyunca yuvarlak kesitli boru (en yüksek değer alınır: dolanan yılanlar üst üste biner).
## pts: eğrinin noktaları, w0 → w1 kalınlık, z: borunun dibinin yüksekliği
static func _rl_tube(g: PackedFloat32Array, pts: PackedVector2Array, w0: float, w1: float, z0: float, z1: float) -> PackedFloat32Array:
	var n := MEDUSA_G
	var cell := 2.0 / n
	for k in pts.size():
		var t := float(k) / maxf(1.0, pts.size() - 1.0)
		var w := lerpf(w0, w1, t)
		var z := lerpf(z0, z1, t)
		var c := pts[k]
		var rc := int(ceil(w / cell)) + 1
		var ci := int((c.x + 1.0) * 0.5 * n)
		var cj := int((c.y + 1.0) * 0.5 * n)
		for j in range(maxi(cj - rc, 0), mini(cj + rc, n - 1) + 1):
			var y := (j + 0.5) / n * 2.0 - 1.0
			for i in range(maxi(ci - rc, 0), mini(ci + rc, n - 1) + 1):
				var x := (i + 0.5) / n * 2.0 - 1.0
				var d := Vector2(x, y).distance_to(c) / w
				if d < 1.0:
					var v := z + w * 0.85 * sqrt(1.0 - d * d)
					if v > g[j * n + i]:
						g[j * n + i] = v
	return g


## Yılan: gövde + uçta baş (gövdeden biraz iri, sivri burunlu damla) ve gözleri (kir haritasına koyu nokta)
## (Packed diziler değerle geçer: ikisi birlikte döner)
static func _rl_snake(g: PackedFloat32Array, dirt: PackedFloat32Array, pts: PackedVector2Array, w: float, z: float, head := true) -> Array:
	g = _rl_tube(g, pts, w, w * 0.8, z, z + 0.01)
	if not head or pts.size() < 2:
		return [g, dirt]
	var tip := pts[pts.size() - 1]
	var dir := (tip - pts[pts.size() - 2]).normalized()
	var side := Vector2(-dir.y, dir.x)
	var hp := PackedVector2Array()
	for k in 7:
		hp.append(tip + dir * (k * w * 0.32))
	# Baş: arkası geniş, burnu sivri (kalınlık azalarak)
	g = _rl_tube(g, hp, w * 1.5, w * 0.6, z + 0.02, z + 0.01)
	for s: float in [-1.0, 1.0]:
		var e := tip + dir * w * 0.8 + side * s * w * 0.8
		var n := MEDUSA_G
		var i := clampi(int((e.x + 1.0) * 0.5 * n), 0, n - 1)
		var j := clampi(int((e.y + 1.0) * 0.5 * n), 0, n - 1)
		for dj in range(-1, 2):
			for di in range(-1, 2):
				var ii := clampi(i + di, 0, n - 1)
				var jj := clampi(j + dj, 0, n - 1)
				dirt[jj * n + ii] = maxf(dirt[jj * n + ii], 0.85 if di == 0 and dj == 0 else 0.4)
	return [g, dirt]


## Sinüslü eğri: a noktasından b noktasına, yanlara dalgalanarak (amp, kaç dalga, evre)
static func _wavy(a: Vector2, b: Vector2, amp: float, waves: float, ph: float, n := 40) -> PackedVector2Array:
	var out := PackedVector2Array()
	var d := b - a
	var side := Vector2(-d.y, d.x).normalized()
	for k in n + 1:
		var t := float(k) / n
		out.append(a + d * t + side * amp * sin(t * TAU * waves + ph) * (0.35 + 0.65 * t))
	return out


## Kabartmanın yükseklik alanı (metre; baş koordinatları p ∈ [-1, 1]², y yukarı, ±1 = bloğun yarı yüksekliği) ve
## oyuk kiri haritası (0 temiz … 1 koyu). Bir kez hesaplanır.
static func _medusa_fields() -> void:
	if not _medusa_relief.is_empty():
		return
	var n := MEDUSA_G
	var face := PackedFloat32Array()
	face.resize(n * n)
	var hair := PackedFloat32Array()
	hair.resize(n * n)
	var dirt := PackedFloat32Array()
	dirt.resize(n * n)
	# Yüz özellikleri "yüz biriminde" yazılır, sonra ölçeklenir (S): yüz bloğun yüksekliğinin üçte ikisini doldurur
	var S := 1.18
	var fc := Vector2(0.0, -0.04)
	# Başın kütlesi: saçın altında geniş, alçak kubbe
	face = _rl_add(face, Vector2(0.0, 0.0), Vector2(0.97, 0.98), 0.08)
	# Yüz: dolgun oval (alın – çene)
	face = _rl_add(face, fc + Vector2(0.0, -0.06) * S, Vector2(0.46, 0.6) * S, 0.2)
	for sx: float in [-1.0, 1.0]:
		# Dolgun yanaklar
		face = _rl_add(face, fc + Vector2(0.25 * sx, -0.2) * S, Vector2(0.19, 0.19) * S, 0.07, true)
		# Göz çukuru (kaşın altı oyuk) ve iri, ağır göz kapaklı göz küresi (bebeksiz)
		face = _rl_add(face, fc + Vector2(0.19 * sx, 0.11) * S, Vector2(0.16, 0.11) * S, -0.075, true)
		face = _rl_add(face, fc + Vector2(0.19 * sx, 0.095) * S, Vector2(0.115, 0.068) * S, 0.06)
		# Üst göz kapağı: gözün üstünde kalın kıvrım, altında torba
		face = _rl_add(face, fc + Vector2(0.19 * sx, 0.145) * S, Vector2(0.13, 0.04) * S, 0.03)
		face = _rl_add(face, fc + Vector2(0.19 * sx, 0.035) * S, Vector2(0.1, 0.03) * S, 0.015)
		# Kaş kemeri
		var brow := PackedVector2Array()
		for k in 13:
			var t := float(k) / 12.0 * 2.0 - 1.0
			brow.append(fc + Vector2(0.19 * sx + t * 0.16, 0.245 - 0.06 * t * t) * S)
		face = _rl_tube(face, brow, 0.04 * S, 0.032 * S, 0.06, 0.06)
		# Burun kanatları (geniş burun)
		face = _rl_add(face, fc + Vector2(0.08 * sx, -0.17) * S, Vector2(0.06, 0.05) * S, 0.05)
		# Ağız köşesi çukuru
		face = _rl_add(face, fc + Vector2(0.17 * sx, -0.34) * S, Vector2(0.045, 0.05) * S, -0.04, true)
	# Burun sırtı: kaşların arasından aşağı genişleyerek
	var nose := PackedVector2Array()
	for k in 11:
		nose.append(fc + Vector2(0.0, 0.17 - 0.033 * k) * S)
	face = _rl_tube(face, nose, 0.045 * S, 0.085 * S, 0.14, 0.2)
	face = _rl_add(face, fc + Vector2(0.0, -0.16) * S, Vector2(0.075, 0.06) * S, 0.04)
	# Kalın dudaklar (üst ve alt) ve aralarındaki ağız yarığı
	face = _rl_add(face, fc + Vector2(0.0, -0.31) * S, Vector2(0.155, 0.05) * S, 0.07)
	face = _rl_add(face, fc + Vector2(0.0, -0.395) * S, Vector2(0.135, 0.058) * S, 0.08)
	face = _rl_add(face, fc + Vector2(0.0, -0.352) * S, Vector2(0.15, 0.016) * S, -0.07, true)
	# Çene
	face = _rl_add(face, fc + Vector2(0.0, -0.53) * S, Vector2(0.17, 0.1) * S, 0.05)
	# Saç: yüzün çevresinde 9 kalın yılan; alından ve yanlardan dalgalanarak dışa uzanır, çoğunun ucunda baş
	for k in 9:
		var a := deg_to_rad(lerpf(-30.0, 210.0, k / 8.0))
		var d := Vector2(cos(a), sin(a))
		var from := fc + d * Vector2(0.5, 0.66) * S
		var to := fc + d * Vector2(0.94 / S, 0.94 / S) * S
		var sr := _rl_snake(hair, dirt, _wavy(from, to, 0.08, 1.0, k * 1.9), 0.075, 0.12, k % 4 != 2)
		hair = sr[0]
		dirt = sr[1]
	# Alın çevresinde birbirine dolanan iki kalın yılan (dalga evreleri ters: örgü gibi üst üste biner)
	for row in 2:
		var arc := PackedVector2Array()
		for k in 120:
			var t := float(k) / 119.0
			var a := deg_to_rad(lerpf(-25.0, 205.0, t))
			var rr := 0.6 + 0.05 * sin(t * TAU * 4.0 + PI * row)
			arc.append(fc + Vector2(cos(a) * rr * 0.86, sin(a) * rr * 1.1) * S)
		hair = _rl_tube(hair, arc, 0.058, 0.058, 0.13 + 0.02 * row, 0.13 + 0.02 * row)
	# Kulak hizasında yılan düğümü: iki kısa yılan çaprazlanır, üstünde küçük kanat tüyleri
	for sx: float in [-1.0, 1.0]:
		var c := fc + Vector2(0.53 * sx, -0.08) * S
		var sr := _rl_snake(hair, dirt, _wavy(c + Vector2(-0.08 * sx, 0.12), c + Vector2(0.12 * sx, -0.16), 0.03, 1.0, 0.0, 18), 0.05, 0.16, false)
		hair = sr[0]
		dirt = sr[1]
		sr = _rl_snake(hair, dirt, _wavy(c + Vector2(-0.06 * sx, -0.14), c + Vector2(0.14 * sx, 0.1), 0.03, 1.0, 1.0, 18), 0.05, 0.19, true)
		hair = sr[0]
		dirt = sr[1]
		for f in 4:
			var fa := deg_to_rad(50.0 + f * 15.0)
			var root := c + Vector2(0.03 * sx, 0.17)
			var tip := root + Vector2(cos(fa) * sx, sin(fa)) * (0.19 - f * 0.025)
			hair = _rl_tube(hair, PackedVector2Array([root, root.lerp(tip, 0.5), tip]), 0.03, 0.014, 0.15, 0.12)
	# Çenenin altında düğümlenen iki yılan (başları yanlara bakar)
	for sx: float in [-1.0, 1.0]:
		var pts := _wavy(Vector2(-0.4 * sx, -0.62), Vector2(0.32 * sx, -0.88), 0.04, 1.0, 0.5, 30)
		var sr := _rl_snake(hair, dirt, pts, 0.06, 0.07 + (0.035 if sx > 0.0 else 0.0), true)
		hair = sr[0]
		dirt = sr[1]
	# Birleşim: yüz ve saçın büyüğü; kenarlarda sıfıra iner (bloğun yuvarlatılmış köşesine dokunmaz)
	var rel := PackedFloat32Array()
	rel.resize(n * n)
	for j in n:
		var y := (j + 0.5) / n * 2.0 - 1.0
		for i in n:
			var x := (i + 0.5) / n * 2.0 - 1.0
			var edge := 1.0 - smoothstep(0.86, 0.99, maxf(absf(x), absf(y)))
			rel[j * n + i] = maxf(face[j * n + i], hair[j * n + i]) * edge
	# Oyuk kiri: çevresinin ortalamasından alçak yerler (göz çukuru, dudak arası, yılanların arası) koyu
	for j in n:
		for i in n:
			var s := 0.0
			var c := 0
			for dj in range(-4, 5, 4):
				for di in range(-4, 5, 4):
					var ii := clampi(i + di, 0, n - 1)
					var jj := clampi(j + dj, 0, n - 1)
					s += rel[jj * n + ii]
					c += 1
			var cav := clampf((s / c - rel[j * n + i]) * 22.0, 0.0, 1.0)
			dirt[j * n + i] = maxf(dirt[j * n + i], cav * 0.85)
	_medusa_relief = rel
	_medusa_dirt = dirt


static func _rl_sample(g: PackedFloat32Array, p: Vector2) -> float:
	var n := MEDUSA_G
	var fx := clampf((p.x + 1.0) * 0.5 * n - 0.5, 0.0, n - 1.001)
	var fy := clampf((p.y + 1.0) * 0.5 * n - 0.5, 0.0, n - 1.001)
	var i := int(fx)
	var j := int(fy)
	var u := fx - i
	var v := fy - j
	return lerpf(lerpf(g[j * n + i], g[j * n + i + 1], u), lerpf(g[(j + 1) * n + i], g[(j + 1) * n + i + 1], u), v)


## Köşeleri yuvarlanmış, kaba yontulmuş taş blok (yarı ölçü hx, köşe yarıçapı r). Ön yüz (+z) yüksek çözünürlüklü
## ve kabartmalı (relief true), öteki yüzler seyrek. Bir iki köşe kırık (çentik). kind: "side" | "inv" | "" (kabartmasız)
static func _rounded_block(half: Vector3, r: float, front_n: int, side_n: int, kind: String, tone: Color, seed_i: int) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_i
	# Kırık köşeler: iki köşe rastgele çentikli
	var chips: Array[Vector3] = []
	for k in 3:
		chips.append(Vector3(half.x * (1.0 if rng.randf() < 0.5 else -1.0), half.y * (1.0 if k != 1 else -1.0), half.z * (1.0 if rng.randf() < 0.5 else -1.0)))
	var faces := [[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)], [Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
		[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)], [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
		[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)], [Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)]]
	var inner := half - Vector3(r, r, r)
	for f: Array in faces:
		var nrm: Vector3 = f[0]
		var au: Vector3 = f[1]
		var av: Vector3 = f[2]
		var front := nrm.z > 0.5 and kind != ""
		var n := front_n if front else side_n
		var grid: Array = []
		for j in n + 1:
			var row: Array = []
			for i in n + 1:
				var u := float(i) / n * 2.0 - 1.0
				var v := float(j) / n * 2.0 - 1.0
				var s := (nrm + au * u + av * v) * half
				var c := s.clamp(-inner, inner)
				var dn := (s - c)
				var nn := dn.normalized() if dn.length() > 0.0001 else nrm
				var p := c + nn * r
				# Kaba yontu: hafif dalgalı yüzey; kırık köşelerde içe çentik
				var wob := sin(p.x * 7.1 + p.y * 3.3) * sin(p.y * 5.7 - p.z * 4.1) * 0.012
				for ch: Vector3 in chips:
					var kc := maxf(0.0, 1.0 - p.distance_to(ch) / 0.34)
					wob -= 0.07 * kc * kc
				p += nn * wob
				var col := tone
				if front:
					var lp := Vector2(p.x, p.y) / half.y
					var hp := Vector2(lp.y, -lp.x) if kind == "side" else -lp
					var rel := _rl_sample(_medusa_relief, hp)
					p += nrm * rel
					col = tone * (1.0 - 0.68 * _rl_sample(_medusa_dirt, hp))
					col = col.lerp(tone.lightened(0.12), clampf(rel * 2.5, 0.0, 1.0) * 0.4)
				else:
					col = tone.darkened(0.06 + 0.05 * sin(p.x * 3.0 + p.z * 2.0))
				row.append([p, col])
			grid.append(row)
		for j in n:
			for i in n:
				var a: Array = grid[j][i]
				var b: Array = grid[j][i + 1]
				var c2: Array = grid[j + 1][i + 1]
				var d: Array = grid[j + 1][i]
				for vtx: Array in [a, c2, b, a, d, c2]:
					st.set_color(vtx[1])
					st.add_vertex(vtx[0])
	st.index()
	st.generate_normals()
	return st.commit()


static func _medusa_mesh(kind: String) -> Mesh:
	if _medusa_meshes.has(kind):
		return _medusa_meshes[kind]
	_medusa_fields()
	var m := _rounded_block(MEDUSA_HALF, 0.12, 64, 5, kind, Color("a9a596"), 71 if kind == "side" else 93)
	_medusa_meshes[kind] = m
	return m


## Medusa başı: blok + altında çamura gömülü temel taşı. Yüz +z'ye bakar; blok merkezi kök düğümün ortasında.
func _medusa_head(kind: String) -> Node3D:
	var root := Node3D.new()
	var mat := _medusa_mat()
	var blk := MeshInstance3D.new()
	blk.mesh = _medusa_mesh(kind)
	blk.material_override = mat
	blk.name = "Block"
	root.add_child(blk)
	if not _medusa_meshes.has("base"):
		_medusa_meshes["base"] = _rounded_block(Vector3(0.92, 0.32, 0.58), 0.1, 1, 3, "", Color("7d7a6c"), 17)
	var base := MeshInstance3D.new()
	base.mesh = _medusa_meshes["base"]
	base.material_override = mat
	base.position = Vector3(0, -MEDUSA_HALF.y - 0.3, -0.05)
	base.name = "Footing"
	root.add_child(base)
	return root


func _build_medusa() -> void:
	for m: Array in MEDUSA:
		var c := column(m[0], m[1])
		var head := _medusa_head(m[2])
		# Kaide: bloğun tepesi suyun hemen altında (yüz su yüzünün 0,1–1,6 m altında, kandille seçilir); yüzler güneye
		# (kayığın yanaşacağı tonoz gözüne) dönük
		head.position = Vector3(c.x, MEDUSA_Y, c.z)
		var ex := bay(WELLS[1][0], WELLS[1][1])
		head.rotation.y = atan2(ex.x - c.x, (ex.z + 2.0) - c.z) * 0.45
		head.name = "Medusa_" + String(m[2])
		add_child(head)
		# Nişan noktası: yüzün ortası (tespit karesi bu düğümü hedefler; kare denetimi başı özne sayar)
		var aim := Node3D.new()
		aim.name = "Aim"
		aim.position = Vector3(0, 0, MEDUSA_HALF.z + 0.15)
		head.add_child(aim)
		medusa.append(head)
		var mi := MeshInstance3D.new()
		mi.mesh = _shaft_mesh_from(MEDUSA_Y + MEDUSA_HALF.y - 0.02, true)
		mi.position = Vector3(c.x, 0, c.z)
		mi.material_override = _marble_single(Color("c8c4b8"))
		add_child(mi)
		_silt_yap(head)
	# Köşenin dibi: su berraklaşınca görünen çamurlu taban (yalnız orada; yansımanın yerine)
	var c0 := (column(MEDUSA[0][0], MEDUSA[0][1]) + column(MEDUSA[1][0], MEDUSA[1][1])) * 0.5
	# Kenarı saydamlaşan çamur (dairesel sert kenar "kuru çukur" gibi okunuyordu: denetim 2, D6); ortada kaba dalgalı
	_mud_floor = MeshInstance3D.new()
	var dm := PlaneMesh.new()
	dm.size = Vector2(13.0, 13.0)
	_mud_floor.mesh = dm
	_mud_floor.position = Vector3(c0.x, 0.05, c0.z + 1.0)
	var msh := Shader.new()
	msh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), u.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), u.x), u.y); }
void fragment() {
	vec2 c = UV - vec2(0.5);
	float r = length(c) * 2.0 + 0.18 * (n2(UV * 7.0) - 0.5);
	float m = n2(UV * 26.0) * 0.6 + n2(UV * 61.0) * 0.4;
	ALBEDO = mix(vec3(0.13, 0.12, 0.08), vec3(0.24, 0.22, 0.15), m);
	ALPHA = 1.0 - smoothstep(0.3, 0.95, r);
	ROUGHNESS = 0.95;
}
"""
	var mm := ShaderMaterial.new()
	mm.shader = msh
	_mud_floor.material_override = mm
	_mud_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mud_floor.visible = false
	add_child(_mud_floor)


func _marble_single(col: Color) -> ShaderMaterial:
	var m := _marble_shader(false)
	# Tek ağ: INSTANCE_CUSTOM yok; renk uniformla değil, varsayılan beyaz yerine sabit ton
	m.shader.code = m.shader.code.replace("tint = INSTANCE_CUSTOM.rgb;", "tint = vec3(%f, %f, %f);" % [col.r, col.g, col.b]).replace("render_mode cull_back;", "render_mode cull_disabled;")
	return m


## Gövde y0'dan başlar; base: altında Attik sütun kaidesi (iki torus arası oyuk; blok üstüne oturur)
func _shaft_mesh_from(y0: float, base := false) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := []
	if base:
		for q: Array in [[0.0, 0.44], [0.03, 0.5], [0.08, 0.53], [0.14, 0.5], [0.17, 0.44], [0.2, 0.41], [0.25, 0.4],
				[0.28, 0.43], [0.31, 0.44], [0.34, 0.42], [0.37, SHAFT_R + 0.03]]:
			rings.append([y0 + q[0], q[1]])
		_lathe(st, [[y0 - 0.01, 0.0], [y0, 0.44]], 16)
		_lathe(st, rings, 16)
		y0 += 0.37
	_lathe(st, [[y0, SHAFT_R + 0.02], [CAP_Y - 0.35, SHAFT_R - 0.035], [CAP_Y - 0.3, SHAFT_R + 0.025], [CAP_Y - 0.15, SHAFT_R + 0.025], [CAP_Y - 0.1, SHAFT_R - 0.03], [CAP_Y, SHAFT_R - 0.03]], 12)
	st.generate_normals()
	return st.commit()


## Tavus gözü (gözyaşı) sütunu: gövdede eğik dallar ve gözyaşı damlası biçimli göz kabartmaları; dipte ıslak
## Gözyaşı sütunu: budanmış dal kabartmaları ve damla gözler gerçekten oyulu (yükseklik alanından normal); suya öteki
## sütunlar gibi girer (ıslak bant, yosun, bulanığa gömülen gövde). Eskiden desen düz çizgiydi, gövde suyun üstünde kesik bitiyordu
func _build_hen_eye() -> void:
	var c := column(HEN_EYE[0], HEN_EYE[1])
	var govde := """
shader_type spatial;
render_mode RM;
varying vec3 lp;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), u.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), u.x), u.y); }
// x: damlanın çukuru, y: çevresindeki dudak, z: dal kabartması
vec3 oyma(vec2 q) {
	float sut = floor(q.x);
	vec2 f = vec2(fract(q.x) - 0.5, fract(q.y + 0.5 * mod(sut, 2.0)) - 0.5);
	float sivri = f.y > 0.0 ? 1.0 + f.y * 2.6 : 1.0;      // üstü sivri, altı yuvarlak gözyaşı
	float d = length(vec2(f.x * 1.25 * sivri, f.y * 0.82));
	float cukur = 1.0 - smoothstep(0.10, 0.23, d);
	float dudak = smoothstep(0.17, 0.25, d) * (1.0 - smoothstep(0.25, 0.36, d));
	float dal = 1.0 - smoothstep(0.03, 0.11, abs(abs(f.x) - 0.42 + 0.06 * sin(q.y * 6.2831853)));
	return vec3(cukur, dudak, dal * (1.0 - cukur) * 0.55);
}
float yuk(vec2 q) { vec3 o = oyma(q); return o.y * 0.8 + o.z * 0.6 - o.x * 1.1 + n2(q * 9.0) * 0.08; }
void vertex() { lp = VERTEX; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	const float wl = %f;
	float a = atan(lp.x, lp.z) / 6.2831853 + 0.5;
	vec2 q = vec2(a * 8.0, lp.y * 2.1);
	vec3 o = oyma(q);
	float e = 0.02;
	float ust = 1.0 - smoothstep(6.9, 7.2, lp.y);      // boyun halkasında oyma yok
	float h0 = yuk(q);
	float hx = (yuk(q + vec2(e, 0.0)) - h0) / e * ust;
	float hy = (yuk(q + vec2(0.0, e)) - h0) / e * ust;
	vec3 nr = normalize(vec3(lp.x, 0.0, lp.z));
	vec3 tg = vec3(nr.z, 0.0, -nr.x);
	vec3 nn = normalize(nr - tg * hx * 0.16 - vec3(0.0, 1.0, 0.0) * hy * 0.09);
	vec3 col = vec3(0.66, 0.66, 0.60) * (0.88 + 0.2 * n2(vec2(a * 14.0, lp.y * 1.7)));
	col *= 1.0 - o.x * 0.5 * ust;
	col *= 1.0 + (o.y * 0.14 + o.z * 0.1) * ust;
	// Islak: gözlerden aşağı süzülen koyu iz (ağlıyor denmesinin sebebi)
	float iz = smoothstep(0.26, 0.02, abs(fract(q.x) - 0.5 + 0.07 * sin(lp.y * 5.0))) * smoothstep(5.4, 2.4, lp.y);
	col *= 1.0 - iz * 0.34;
	float alg = 1.0 - smoothstep(wl + 0.05, wl + 0.6, lp.y);
	col = mix(col, vec3(0.16, 0.22, 0.14), alg * 0.85);
	float wet = 1.0 - smoothstep(wl, wl + 0.2, lp.y);
	col *= 1.0 - 0.6 * wet;
	if (AYNA < 0.5 && lp.y < wl) { col = mix(col * vec3(0.45, 0.55, 0.5), vec3(0.06, 0.11, 0.095), smoothstep(wl, wl - 0.9, lp.y)); }
	if (AYNA > 0.5) {
		nn.y = -nn.y;
		if (wp.y > wl) { discard; }
		col *= vec3(0.62, 0.72, 0.70) * mix(0.45, 1.0, smoothstep(0.05, 0.7, wl - wp.y)) * mix(0.4, 1.0, smoothstep(3.0, 9.0, length(wp - CAMERA_POSITION_WORLD)));
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ALBEDO = col;
	ROUGHNESS = mix(0.62, 0.26, clamp(iz + wet, 0.0, 1.0));
	SPECULAR = 0.45;
}
""" % WATER_Y
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = govde.replace("RM;", "cull_back;").replace("AYNA", "0.0")
	hen_eye = MeshInstance3D.new()
	hen_eye.mesh = _shaft_mesh(true)
	hen_eye.position = c
	hen_eye.material_override = m
	hen_eye.name = "HenEye"
	add_child(hen_eye)
	var rf := MeshInstance3D.new()
	rf.mesh = _shaft_mesh(false)
	rf.transform = _mirror(Transform3D(Basis(), c))
	var rm := ShaderMaterial.new()
	rm.shader = Shader.new()
	rm.shader.code = govde.replace("RM;", "cull_front;").replace("AYNA", "1.0")
	rf.material_override = rm
	rf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rf)


# ================================================================ balıklar, damlalar, halkalar

func _build_fish() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Yassı gövde (iki üçgen yelpaze) ve kuyruk: 22 cm sazan
	var pts := [Vector3(0, 0, 0.12), Vector3(0.035, 0.0, 0.0), Vector3(0, 0, -0.1), Vector3(-0.035, 0.0, 0.0)]
	for t: Array in [[0, 1, 2], [0, 2, 3]]:
		for k: int in t:
			st.add_vertex(pts[k])
		st.add_vertex(pts[t[0]])
		st.add_vertex(pts[t[2]])
		st.add_vertex(pts[t[1]])
	for v: Vector3 in [Vector3(0, 0, -0.1), Vector3(0.05, 0.0, -0.17), Vector3(-0.05, 0.0, -0.17)]:
		st.add_vertex(v)
	for v: Vector3 in [Vector3(0, 0, -0.1), Vector3(-0.05, 0.0, -0.17), Vector3(0.05, 0.0, -0.17)]:
		st.add_vertex(v)
	st.generate_normals()
	_fish_mm = MultiMesh.new()
	_fish_mm.transform_format = MultiMesh.TRANSFORM_3D
	_fish_mm.mesh = st.commit()
	_fish_mm.instance_count = 48
	var rng := RandomNumberGenerator.new()
	rng.seed = 1545
	for k in 48:
		# Balıklar kuyu ağızlarının ışığında toplanır (Gyllius: "balıklar hava almaya oraya gelir")
		var home: Vector3 = (beams[k % beams.size()]["pos"] as Vector3) if k < 32 else Vector3(rng.randf_range(-60, 60), 0, rng.randf_range(-28, 28))
		_fish.append({"home": Vector3(home.x, WATER_Y - rng.randf_range(0.18, 0.7), home.z), "r": rng.randf_range(0.6, 2.4),
			"w": rng.randf_range(0.2, 0.5) * (1.0 if rng.randf() < 0.5 else -1.0), "a": rng.randf() * TAU, "s": rng.randf_range(0.8, 1.3)})
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _fish_mm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("8a7a4a")
	fm.metallic = 0.3
	fm.roughness = 0.3
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = fm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Fish"
	add_child(mi)


## Olay balığı (ilk kürek evresi): sazan. Sırtı koyu zeytin, böğrü bakır, karnı soluk; pullu, gözü ve solungaç çizgisi belli;
## sırt, karın, göğüs ve çatallı kuyruk yüzgeçleri. Boy 0,45 m, +z burun. Renk köşede, pul deseni UV'de (`carp_mat`)
func carp_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prof := [[0.225, 0.006], [0.215, 0.022], [0.185, 0.042], [0.14, 0.062], [0.08, 0.076], [0.01, 0.077], [-0.06, 0.064], [-0.12, 0.044], [-0.17, 0.025], [-0.195, 0.021]]
	var seg := 14
	var kose := func(i: int, k: int) -> void:
		var z: float = prof[i][0]
		var h: float = prof[i][1]
		var a := TAU * k / seg
		var y := sin(a)
		var renk := Color("4c4a28").lerp(Color("a8803c"), smoothstep(0.75, -0.05, y)).lerp(Color("d8c69a"), smoothstep(-0.2, -0.85, y))
		if absf(z - 0.14) < 0.01:
			renk = renk.darkened(0.35)      # solungaç kapağı
		st.set_color(renk)
		st.set_uv(Vector2(z * 58.0, float(k)))
		st.set_normal(Vector3(cos(a) / 0.45, y, 0.25 * signf(z)).normalized())
		st.add_vertex(Vector3(cos(a) * h * 0.46, y * h * (1.0 if y > 0.0 else 0.86), z))
	for i in prof.size() - 1:
		for k in seg:
			for v: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]:
				kose.call(v[0], v[1])
	var yuzgec := Color("7a4a2a")
	for tri: Array in [[Vector3(0, 0.018, -0.185), Vector3(0, 0.098, -0.292), Vector3(0, 0.0, -0.245)], [Vector3(0, -0.018, -0.185), Vector3(0, 0.0, -0.245), Vector3(0, -0.09, -0.285)],
			[Vector3(0, 0.018, -0.185), Vector3(0, 0.0, -0.245), Vector3(0, -0.018, -0.185)],
			[Vector3(0, 0.07, 0.06), Vector3(0, 0.122, 0.02), Vector3(0, 0.06, -0.03)], [Vector3(0, 0.122, 0.02), Vector3(0, 0.088, -0.09), Vector3(0, 0.05, -0.10)], [Vector3(0, 0.122, 0.02), Vector3(0, 0.05, -0.10), Vector3(0, 0.06, -0.03)],
			[Vector3(0, -0.045, -0.09), Vector3(0, -0.092, -0.135), Vector3(0, -0.028, -0.145)],
			[Vector3(0.03, -0.035, 0.125), Vector3(0.075, -0.085, 0.06), Vector3(0.028, -0.045, 0.085)], [Vector3(-0.03, -0.035, 0.125), Vector3(-0.075, -0.085, 0.06), Vector3(-0.028, -0.045, 0.085)]]:
		for v: Vector3 in tri:
			st.set_color(yuzgec.lerp(Color("b0703a"), clampf((v.y + 0.09) * 3.0, 0.0, 1.0)))
			st.set_uv(Vector2(-99, 0))
			st.set_normal(Vector3(0.9, 0.4, 0).normalized())
			st.add_vertex(v)
	for sx: float in [-1.0, 1.0]:      # gözler
		var g := Vector3(sx * 0.0165, 0.013, 0.188)
		for k in 6:
			for v: Vector3 in [Vector3.ZERO, Vector3(0, cos(TAU * k / 6.0), sin(TAU * k / 6.0)), Vector3(0, cos(TAU * (k + 1) / 6.0), sin(TAU * (k + 1) / 6.0))]:
				st.set_color(Color("0a0806"))
				st.set_uv(Vector2(-99, 0))
				st.set_normal(Vector3(sx, 0, 0))
				st.add_vertex(g + v * 0.007 + Vector3(sx * (0.004 if v == Vector3.ZERO else 0.0), 0, 0))
	return st.commit()


## Sazanın malzemesi: pul deseni, ıslak parıltı; suyun altındayken bulanığa karışır (bembeyaz plastik gibi parlıyordu)
func carp_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 col = COLOR.rgb * COLOR.rgb;
	if (UV.x > -50.0) {
		vec2 q = vec2(UV.x, UV.y + 0.5 * mod(floor(UV.x), 2.0));
		vec2 f = vec2(fract(q.x), fract(q.y) - 0.5);
		float kenar = smoothstep(0.34, 0.5, length(vec2((f.x - 0.15) * 0.62, f.y)));
		float govde = 1.0 - smoothstep(6.0, 8.0, UV.x);      // başta pul yok
		col *= mix(1.0, mix(1.25, 0.45, kenar), govde);
	}
	float derin = clamp((%f - wp.y) * 1.3 + 0.28, 0.0, 0.85) * step(wp.y, %f);
	ALBEDO = mix(col, vec3(0.02, 0.045, 0.04), derin);
	EMISSION = col * 0.16 * (1.0 - derin);
	ROUGHNESS = 0.24;
	SPECULAR = 0.7;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
""" % [WATER_Y, WATER_Y]
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


## Halkalar: suyun yüzünde yayılan üç ince dalga sırtı (ışığa bakan yanı parlak, ötesi koyu; yumuşak kenar). Eskiden
## 24 köşeli, 8 cm enli düz boya çemberlerdi: yakından plastik kasnak gibi duruyordu
func _build_rings() -> void:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float guc = 0.0;
uniform float ilk = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec2 d = p / max(r, 0.001);
	float s = 0.0;
	for (int k = 0; k < 3; k++) {
		float m = 0.92 - float(k) * mix(0.10, 0.23, ilk);
		float w = 0.030 + 0.012 * float(k);
		float x = (r - m) / w;
		s += exp(-x * x) * (1.0 - 0.3 * float(k)) - exp(-(x + 1.6) * (x + 1.6)) * 0.5 * (1.0 - 0.3 * float(k));
	}
	// sırtın ışığı: bakışa dönük yan parlar
	vec2 v = normalize(CAMERA_POSITION_WORLD.xz - wp.xz + vec2(0.001));
	float yan = 0.55 + 0.45 * dot(d, v) + 0.12 * sin(atan(p.y, p.x) * 5.0 + ilk * 6.0);
	vec3 renk = s > 0.0 ? vec3(0.62, 0.72, 0.74) : vec3(0.0, 0.015, 0.02);
	ALBEDO = renk;
	ALPHA = clamp(abs(s) * yan, 0.0, 1.0) * guc * (1.0 - smoothstep(0.96, 1.0, r));
}
"""
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	for k in 14:
		var rm := ShaderMaterial.new()
		rm.shader = sh
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = rm
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_rings.append(mi)


## Su yüzünde genişleyen halka (damla, kürek, düşen taş). size: son yarıçap (m)
func ring(at: Vector3, size := 0.6, secs := 1.4) -> void:
	var mi := _rings[_ring_i % _rings.size()]
	_ring_i += 1
	mi.visible = true
	mi.position = Vector3(at.x, WATER_Y + 0.01, at.z)
	mi.scale = Vector3(0.05, 1.0, 0.05)
	var mat := mi.material_override as ShaderMaterial
	mat.set_shader_parameter("guc", 0.75)
	mat.set_shader_parameter("ilk", 0.0)
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3(size * 1.08, 1.0, size * 1.08), secs).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_property(mat, "shader_parameter/guc", 0.0, secs)
	tw.tween_property(mat, "shader_parameter/ilk", 1.0, secs)
	tw.chain().tween_callback(func(): mi.visible = false)


## Suyu bir noktanın çevresinde berraklaştırır (r = 0: kapalı)
var _silt: Array[MeshInstance3D] = []
static var _silt_sh: Shader


## Taş yüzü örten çamur yığını: kandil suya eğilince dağılır (yüzler sarsıntı sürerken uzaktan seçiliyordu; "dipte
## çamurdan başka şey görmedim" sözünün karşılığı da yoktu)
func _silt_yap(head: Node3D) -> void:
	if _silt_sh == null:
		_silt_sh = Shader.new()
		_silt_sh.code = """
shader_type spatial;
render_mode cull_disabled;
uniform float erime = 0.0;
varying vec3 yp;
float h3(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n3(vec3 p) { vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1,0,0)), f.x), mix(h3(i + vec3(0,1,0)), h3(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h3(i + vec3(0,0,1)), h3(i + vec3(1,0,1)), f.x), mix(h3(i + vec3(0,1,1)), h3(i + vec3(1,1,1)), f.x), f.y), f.z); }
void vertex() {
	yp = VERTEX;
	VERTEX.y -= erime * 0.35 * (VERTEX.y + 1.3);
	VERTEX.xz *= 1.0 + erime * 0.18;
}
void fragment() {
	float n = n3(yp * 6.0) * 0.6 + n3(yp * 17.0) * 0.4;
	if (n < erime * 1.05) { discard; }
	ALBEDO = mix(vec3(0.12, 0.11, 0.075), vec3(0.23, 0.205, 0.14), n);
	ROUGHNESS = 0.97;
	SPECULAR = 0.1;
}
"""
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gurultu := FastNoiseLite.new()
	gurultu.seed = 44
	gurultu.frequency = 0.9
	var na := 36
	var nb := 18
	for j in nb + 1:
		for i in na + 1:
			var a := TAU * i / na
			var b := PI * j / nb
			var d := Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a))
			var g := pow(pow(absf(d.x), 4.0) + pow(absf(d.y), 4.0) + pow(absf(d.z), 4.0), 0.25)
			var q := Vector3(d.x / g * (MEDUSA_HALF.x + 0.14), d.y / g * (MEDUSA_HALF.y + 0.005), d.z / g * (MEDUSA_HALF.z + 0.32))
			var alt := clampf(-q.y / MEDUSA_HALF.y, 0.0, 1.0)
			q.x *= 1.0 + 0.4 * alt
			q.z *= 1.0 + 0.4 * alt
			q += Vector3(d.x, 0.0, d.z) * gurultu.get_noise_3dv(q * 1.6) * 0.09
			q.y -= absf(gurultu.get_noise_2d(q.x * 2.0 + 9.0, q.z * 2.0)) * 0.05
			st.add_vertex(q)
	for j in nb:
		for i in na:
			var k := j * (na + 1) + i
			for v: int in [k, k + na + 1, k + 1, k + 1, k + na + 1, k + na + 2]:
				st.add_index(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Camur"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = _silt_sh
	m.set_shader_parameter("erime", 0.0)      # yazılmamış değer Tween'de yok sayılır: çamur hiç dağılmıyor, yüzler açılmıyordu
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.transform = head.transform
	_silt.append(mi)


func silt_clear(secs: float) -> void:
	for mi in _silt:
		if not is_instance_valid(mi) or not mi.visible:
			continue
		var tw := mi.create_tween()
		tw.tween_property(mi.material_override, "shader_parameter/erime", 1.0, maxf(secs, 0.05)).from(0.0).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(mi.hide)


func clear_water(at: Vector3, r: float) -> void:
	var m := water.material_override as ShaderMaterial
	m.set_shader_parameter("clear_pos", at)
	m.set_shader_parameter("clear_r", r)
	for rm in _reflected_mats:
		rm.set_shader_parameter("clear_zone", Vector4(at.x, 0.0, at.z, r * 0.92))
	if _mud_floor:
		_mud_floor.visible = r > 0.0


func _process(delta: float) -> void:
	_t += delta
	# Balıklar: evlerinin çevresinde dolanır; ışığın yakınındakiler hızlanır
	for k in _fish.size():
		var f: Dictionary = _fish[k]
		f["a"] = float(f["a"]) + float(f["w"]) * delta * float(f["s"])
		var a: float = f["a"]
		var r: float = f["r"]
		var home: Vector3 = f["home"]
		var p := home + Vector3(cos(a) * r, sin(_t * 0.7 + k) * 0.05, sin(a) * r)
		var dir := Vector3(-sin(a), 0, cos(a)) * signf(float(f["w"]))
		var b := Basis.looking_at(dir, Vector3.UP).rotated(Vector3.UP, PI)
		b = b.rotated(dir.normalized(), sin(_t * 9.0 + k) * 0.15)
		_fish_mm.set_instance_transform(k, Transform3D(b, p))
	# Damlalar: tavandan arada bir, oyuncunun yakınına
	_drip_t -= delta
	if _drip_t <= 0.0:
		_drip_t = randf_range(0.6, 1.8)
		var p := focus + Vector3(randf_range(-9, 9), 0, randf_range(-9, 9))
		ring(p, randf_range(0.25, 0.5) * damla_boy, 1.2)
		if randf() < 0.35:
			Audio.sfx_at("damla", p, -22.0, randf_range(1.49, 1.77))
	# Huzmelerin dibindeki ışık: oyuncuya en yakın iki kuyu
	var order: Array = beams.duplicate()
	order.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return (x["pos"] as Vector3).distance_squared_to(focus) < (y["pos"] as Vector3).distance_squared_to(focus))
	for k in _beam_lights.size():
		var l := _beam_lights[k]
		if k < order.size():
			l.global_position = (order[k]["pos"] as Vector3) + Vector3(0, 3.4, 0)
			l.light_energy = 0.9 * daylight
		l.visible = daylight > 0.05
	if _beam_card:
		_beam_card.albedo_color.a = 0.5 * daylight
	_pool_mat.set_shader_parameter("strength", 0.55 * daylight)
	if not is_equal_approx(_gun_son, daylight):
		_gun_son = daylight
		_agiz_mat().set_shader_parameter("gun", daylight)
		if _kiler_kapi_mat:
			_kiler_kapi_mat.set_shader_parameter("gun", daylight)
			_kiler_gunes.light_energy = KILER_GUNES * daylight
			(_kiler_huzme.material_override as ShaderMaterial).set_shader_parameter("guc", daylight)


# ================================================================ çarpışma

func _build_collision() -> void:
	body = StaticBody3D.new()
	body.name = "CisternBody"
	add_child(body)
	for i in NX:
		for j in NZ:
			var cs := CollisionShape3D.new()
			var sh := CylinderShape3D.new()
			sh.radius = SHAFT_R + 0.04
			sh.height = IMPOST_Y
			cs.shape = sh
			cs.position = column(i, j) + Vector3(0, IMPOST_Y * 0.5, 0)
			body.add_child(cs)
	for spec: Array in [[Vector3(0, 6, -HALF_Z - 0.5), Vector3(HALF_X * 2 + 2, 14, 1)], [Vector3(0, 6, HALF_Z + 0.5), Vector3(HALF_X * 2 + 2, 14, 1)],
			[Vector3(-HALF_X - 0.5, 6, 0), Vector3(1, 14, HALF_Z * 2 + 2)], [Vector3(HALF_X + 0.5, 6, 0), Vector3(1, 14, HALF_Z * 2 + 2)],
			[Vector3(0, -0.5, 0), Vector3(HALF_X * 2, 1, HALF_Z * 2)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = spec[1]
		cs.shape = bs
		cs.position = spec[0]
		body.add_child(cs)
	_kiler_katisi()


## Yakovos'un kileri ve kuyusunun bacası: kuyu ağzı açık döşeme, dört duvar (kapının eşiği kapalı: ardı boyalı avlu), tavan,
## bilezik, fıçı, raf; bacanın çevresi. Sarnıç serbest gezilirse döşemede durulur (bkz. log/denetim/ortak_istek.md: suda yüzme yok).
func _kiler_katisi() -> void:
	var c := Vector3(exit_well.x, IMPOST_Y + VAULT_H + 4.6, exit_well.z)
	var hw := 1.8
	var ag := 0.65
	var kb := StaticBody3D.new()
	kb.name = "KilerBody"
	kb.position = c
	kb.set_meta("no_climb", true)
	add_child(kb)
	var ek := func(boy: Vector3, p: Vector3, yaw := 0.0) -> void:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = boy
		cs.shape = bs
		cs.transform = Transform3D(Basis(Vector3.UP, yaw), p)
		kb.add_child(cs)
	for s: float in [-1.0, 1.0]:
		ek.call(Vector3(hw * 2.0, 0.2, hw - ag), Vector3(0, -0.1, s * (hw + ag) * 0.5))
		ek.call(Vector3(hw - ag, 0.2, ag * 2.0), Vector3(s * (hw + ag) * 0.5, -0.1, 0))
		ek.call(Vector3(0.2, 2.5, hw * 2.0), Vector3(s * hw, 1.25, 0))
		ek.call(Vector3(hw * 2.0, 2.5, 0.2), Vector3(0, 1.25, s * hw))
	ek.call(Vector3(hw * 2.0, 0.1, hw * 2.0), Vector3(0, 2.55, 0))
	ek.call(Vector3(0.42, 2.0, 2.8), Vector3(-hw + 0.3, 1.0, -0.25))
	ek.call(Vector3(0.6, 0.9, 0.6), Vector3(-hw + 0.52, 0.45, hw - 0.56))
	ek.call(Vector3(1.8, 0.55, 0.5), Vector3(0.23, 0.27, -hw + 0.42))
	for k in 12:
		var a := TAU * k / 12.0
		var y := Vector3(sin(a), 0, cos(a))
		ek.call(Vector3(0.46, 0.44, 0.3), y * 0.82 + Vector3(0, 0.16, 0), a)
		ek.call(Vector3(0.4, 5.4, 0.2), y * 0.72 + Vector3(0, -2.75, 0), a)


## Gemi/kayık için: p noktası (x, z) bir sütuna ya da duvara r'den yakın mı; yakınsa itme vektörü (yoksa ZERO)
func push_out(p: Vector3, r: float) -> Vector3:
	var out := Vector3.ZERO
	var nc: Array = nearest_column(p)
	var c: Vector3 = nc[0]
	var d: float = nc[1]
	var lim := SHAFT_R + r
	if d < lim:
		var dir := Vector3(p.x - c.x, 0, p.z - c.z)
		if dir.length() < 0.001:
			dir = Vector3.RIGHT
		out += dir.normalized() * (lim - d)
	for o: Dictionary in obstacles:
		var a: Vector3 = o["a"]
		var ab: Vector3 = (o["b"] as Vector3) - a
		var q := Vector3(p.x, 0, p.z)
		var t := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var dv := q - (a + ab * t)
		var ol: float = float(o["r"]) + r
		if dv.length() < ol:
			out += (dv.normalized() if dv.length() > 0.001 else Vector3.RIGHT) * (ol - dv.length())
	var mx := HALF_X - 0.6 - r
	var mz := HALF_Z - 0.6 - r
	if p.x < -mx:
		out.x += -mx - p.x
	elif p.x > mx:
		out.x += mx - p.x
	if p.z < -mz:
		out.z += -mz - p.z
	elif p.z > mz:
		out.z += mz - p.z
	return out
