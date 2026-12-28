class_name WallFight
extends Node3D
## Bizans surunda savaşın hikâyedeki işleri (LandWalls düzeni: dış sur z 14–16, yürüyüş yolu y 8, gedik x=0):
##   · kaynar yağ kazanları: dış surun yürüyüş yolunda, altında ateş; başında biri karıştırır, biri kaldıraçla devirir.
##     Dökülen yağ sur dibine iner, buhar ve duman kalkar; altındaki saldıranlar tutuşur.
##   · yanan saldıranlar: alev alan asker çırpınarak geri kaçar, düşer, alevi söner.
##   · onarım ekibi: depo ile gedik arasında sepetle toprak, fıçı, kalas taşıyanlar; gedikte kazık çakanlar ve taş
##     dizenler (Bölüm 20'de Tolga da bu ekiptedir).
## Bütün kişiler canlı karakterdir (Person / Soldier). Kök "garrison" grubundadır: fetihte kaldırılır.

const MUTFAK := preload("res://scripts/level/mutfak.gd")
var cauldrons: Array = []        # {node, pot, stream, pos, t}
var burning: Array = []          # {node, flames, light, t, dir}
var crew: Array = []             # {node, a, b, t, speed}
var builders: Array = []         # gedikte iş başındaki işçiler (add_builders)
var rng := RandomNumberGenerator.new()
var _t := 0.0
## Son replikte konuşan (dodge verir): görüş çizgisi replik boyunca onun bugünkü yerinden de ölçülür (_gap)
var _konusan: Node3D = null
## Bölüm bağdaştırıcısı (SurSet): verilirse moloz yamacı yeni setten; null: LandWalls (bugünkü davranış)
var sur: SurSet = null


func _ry(x: float, z: float) -> float:
	return LandWalls.rubble_y(x, z) if sur == null else sur.moloz_y(x, z)


func _ready() -> void:
	add_to_group("garrison")
	add_to_group("sight_dodgers")
	rng.seed = 5320


# ---------------------------------------------------------------- kaynar yağ

## Yürüyüş yolunda kazan (pos: kazanın yeri, y = yol). Dökülen yağ +Z yönünde sur dibine iner.
## adam: Callable(ebeveyn, yer, yaw, sira 0 karıştıran / 1 kolda duran) -> Person; verilmezse kazanın başında sur garnizonu durur
func add_cauldron(pos: Vector3, seed := 0, adam := Callable()) -> Dictionary:
	var c := Node3D.new()
	c.position = pos
	add_child(c)
	# Taş ocak, içinde kor ve alev
	MUTFAK.sur_ocagi(c, 0.52)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.6, 0)
	light.light_color = Color("ff8a3a")
	light.light_energy = 1.6
	light.omni_range = 6.0
	c.add_child(light)
	# Demir sehpa ve devrilebilen kazan (pivot: ön kulplar, sur tarafı)
	for sx: float in [-0.6, 0.6]:
		Props.cyl(c, 0.035, 1.2, Vector3(sx, 0.6, 0.35), Color("3a3a40"), Vector3.ZERO, 10)
	Props.cyl(c, 0.028, 1.3, Vector3(0, 1.15, 0.35), Color("3a3a40"), Vector3(0, 0, 90), 10)
	var pivot := Node3D.new()
	pivot.position = Vector3(0, 1.1, 0.35)
	c.add_child(pivot)
	var pot := Node3D.new()
	pot.position = Vector3(0, -0.35, -0.35)
	pivot.add_child(pot)
	MUTFAK.yag_kazani(pot, 0.84)
	var steam := Vfx.steam(c, Vector3(0, 1.5, 0))
	# Başında iki adam: biri kazanı karıştırır, biri devirme kolunda bekler
	# Ocak ve kazan katı (sur yolunda içinden yürünüyordu); başındaki iki adamın yeri dışında kalır
	# (en 1,3: dövüşürken yanına sıkışan oyuncunun gözü kazanın içine giriyordu)
	var sb := Props.solid(c, Vector3(1.3, 1.4, 0.9), Vector3(0, 0.7, 0.1), Color.WHITE)
	sb.get_child(0).visible = false
	sb.set_meta("no_climb", true)
	var stir: Person
	var lever: Person
	if adam.is_valid():
		stir = adam.call(c, Vector3(-1.02, 0, -0.34), PI * 0.4, 0)
		lever = adam.call(c, Vector3(0.98, 0, -0.62), -PI * 0.25, 1)
	else:
		stir = Garrison.man(c, Vector3(-1.02, 0, -0.34), PI * 0.4, seed + 1, "", "stir")
		lever = Garrison.man(c, Vector3(0.98, 0, -0.62), -PI * 0.25, seed + 2, "")
	var d := {"node": c, "pivot": pivot, "pos": pos, "t": -1.0, "light": light, "men": [stir, lever], "steam": steam}
	cauldrons.append(d)
	return d


## Kazanı devirir: yağ sur dibine (hedef) iner; hedefin çevresindeki saldıranlar tutuşur. Süreyi döndürür.
func pour(d: Dictionary, target: Vector3, burn_count := 2) -> float:
	if float(d["t"]) >= 0.0:
		return 0.0
	d["t"] = 0.0
	var pivot: Node3D = d["pivot"]
	var tw := create_tween()
	Audio.sfx_at("gicir", pivot, 0.0, 0.92)      # devrilen kazanın demiri gıcırdar
	tw.tween_property(pivot, "rotation:x", deg_to_rad(75.0), 0.55).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.4)
	tw.tween_property(pivot, "rotation:x", 0.0, 1.0)
	tw.tween_callback(func(): d["t"] = -1.0)
	# Devirme kolundaki adam iki koluyla kolu aşağı bastırır
	var lever: Person = (d["men"] as Array)[1]
	if is_instance_valid(lever) and lever.rig:
		lever.rig.lock += 1
		var lt := create_tween().set_parallel(true)
		lt.tween_property(lever.rig.arm_l, "rotation", Vector3(-1.2, 0, -0.2), 0.3)
		lt.tween_property(lever.rig.arm_r, "rotation", Vector3(-1.2, 0, 0.2), 0.3)
		lt.chain().tween_interval(1.6)
		lt.chain().tween_callback(func():
			if is_instance_valid(lever):
				lever.rig.lock = maxi(lever.rig.lock - 1, 0))
	# Yağ şeridi: kazanın ağzından sur dibine
	# Kazanın ağzı: kazan düğümünün önü (+Z yerel; Haliç surunda kazan denize döndürülür)
	var from: Vector3 = (d["node"] as Node3D).to_global(Vector3(0, 1.2, 0.9))
	_stream(from, target, burn_count, (d["node"] as Node3D).global_position, 0.35)
	return 2.9


## Elde taşınan kaptan dökülen yağ (30o: merdivenin tepesindeki savunucu): kazansız aynı şerit ve yanma
func pour_from(from: Vector3, target: Vector3, burn_count := 1) -> float:
	_stream(from, target, burn_count, Vector3(from.x, target.y, from.z - 1.0), 0.05)
	return 2.4


## Yağ şeridi from → to (delay sonra açılır), dibinde sıçrama, duman ve yananlar. origin: dökülen yerin "içerisi" (yananlar
## ondan uzağa kaçar).
func _stream(from: Vector3, to: Vector3, burn_count: int, origin: Vector3, delay: float) -> void:
	# Kızgın yağ: kabın ağzından kavisle düşen, aşağıda parçalanan akış. Başı iner, sonunda kuyruğu kopup düşer
	# (ucu ucuna gerilmiş düz, saydam bir boruydu: ışın kılıcı gibi duruyordu)
	var stream := MeshInstance3D.new()
	stream.mesh = _akis_ag(to - from)
	var sm := ShaderMaterial.new()
	sm.shader = _akis_golge()
	sm.set_shader_parameter("bas", 0.0)
	sm.set_shader_parameter("son", -0.2)
	stream.material_override = sm
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stream)
	stream.global_transform = Transform3D(Basis.IDENTITY, from)
	var st := create_tween()
	st.tween_interval(delay)
	st.tween_property(sm, "shader_parameter/bas", 1.25, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	st.tween_interval(0.95)
	st.tween_property(sm, "shader_parameter/son", 1.25, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	st.tween_callback(stream.queue_free)
	# Şerit boyunca buhar ve damlalar (kızgın yağ havada tüter)
	get_tree().create_timer(delay + 0.15, false).timeout.connect(func():
		if not is_inside_tree():
			return
		for k in 4:
			Vfx.dust(self, from.lerp(to, 0.15 + k * 0.22) + Vector3(0, 0.2, 0), 0.35))
	get_tree().create_timer(delay + 0.2, false).timeout.connect(func():
		if not is_inside_tree():
			return
		Audio.sfx_at("yag", to, 4.0, 0.90)
		Vfx.dust(self, to + Vector3(0, 0.4, 0), 1.4)
		Vfx.smolder(self, to, 1.2, true)
		# Surdan dışarı: dökülen yerden uzağa (kara surlarında +Z, Haliç surunda kazan denize döner: -Z)
		var away := Vector3(to.x - origin.x, 0.0, to.z - origin.z)
		away = away.normalized() if away.length() > 0.1 else Vector3(0, 0, 1)
		var lat := away.cross(Vector3.UP)
		# Önce dipte duranlar tutuşur; eksik kalan yalnız oyuncunun görmediği bir yerde doğar (gözünün önünde yoktan
		# beliriyorlardı: 26'da 8-12 m önde)
		var kalan := burn_count
		for e: Dictionary in _dip.duplicate():
			var ds: Soldier = e["s"]
			if kalan <= 0:
				break
			if is_instance_valid(ds) and Vector2(ds.global_position.x - to.x, ds.global_position.z - to.z).length() < 3.2:
				_dip.erase(e)
				burn(ds.position, Color(0, 0, 0, 0), away, ds)
				kalan -= 1
		_eksik_yan(kalan, to, lat, away)
		if burn_count > 1:      # tek kişilik döküş merdivendeki oyuncuya (OilHazard): ayağının dibine adam çağrılmaz
			for k in burn_count:
				get_tree().create_timer(1.0 + k * 0.8, false).timeout.connect(_dip_cagir.bind(to, lat, away, burn_count)))


## Dipte bekleyen yetmediyse eksiği oyuncunun görmediği yerde doğar: her karede en çok biri (iki asker tek karede kurulunca takılıyordu)
func _eksik_yan(kalan: int, to: Vector3, lat: Vector3, away: Vector3) -> void:
	for k in kalan:
		if k > 0:
			await KarePayi.new().nefes()
			if not is_inside_tree():
				return
		var at := _burn_spot(to, lat, away, true)
		if at.is_finite():
			burn(at, Color(0, 0, 0, 0), away)


## Akışın ağı: d boyunca düşen kavis; ağızda yassı ve ince, aşağıda yayvan. UV.y yol (0 ağız, 1 dip)
static func _akis_ag(d: Vector3) -> ArrayMesh:
	var yatay := Vector3(d.x, 0.0, d.z)
	var on := yatay.normalized() if yatay.length() > 0.05 else Vector3(0, 0, 1)
	var yan := on.cross(Vector3.UP).normalized()
	const N := 12
	const M := 22
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in M + 1:
		var t := float(j) / M
		var c := yatay * (1.0 - pow(1.0 - t, 1.7)) + Vector3(0, d.y * (0.12 * t + 0.88 * t * t), 0)
		var teg := (yatay * 1.7 * pow(1.0 - t, 0.7) + Vector3(0, d.y * (0.12 + 1.76 * t), 0)).normalized()
		var ust := yan.cross(teg).normalized()
		var en := lerpf(0.17, 0.12, smoothstep(0.0, 0.35, t)) + 0.24 * t * t
		var kal := lerpf(0.04, 0.09, smoothstep(0.0, 0.35, t)) + 0.2 * t * t
		for i in N + 1:
			var a := TAU * i / N
			var n := (yan * cos(a) / en + ust * sin(a) / kal).normalized()
			st.set_normal(n)
			st.set_uv(Vector2(float(i) / N, t))
			st.add_vertex(c + yan * cos(a) * en + ust * sin(a) * kal)
	for j in M:
		for i in N:
			var q := j * (N + 1) + i
			for k: int in [q, q + 1, q + N + 1, q + 1, q + N + 2, q + N + 1]:
				st.add_index(k)
	return st.commit()


static var _akis_sh: Shader
static func _akis_golge() -> Shader:
	if _akis_sh == null:
		_akis_sh = Shader.new()
		_akis_sh.code = """
shader_type spatial;
render_mode cull_back, specular_disabled;
uniform float bas = 0.0;
uniform float son = -0.2;
float h21(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float gn(vec2 p, float sx) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = h21(vec2(mod(i.x, sx), i.y)); float b = h21(vec2(mod(i.x + 1.0, sx), i.y));
	float c = h21(vec2(mod(i.x, sx), i.y + 1.0)); float d = h21(vec2(mod(i.x + 1.0, sx), i.y + 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
void vertex() {
	float v = UV.y;
	VERTEX += NORMAL * (sin(v * 26.0 - TIME * 17.0) * 0.022 + sin(v * 11.0 - TIME * 9.0 + UV.x * 6.283) * 0.03) * smoothstep(0.05, 0.5, v);
}
void fragment() {
	float v = UV.y;
	// iplikler akis boyunca uzar (enine halkalar bambu gibi duruyordu)
	float kay = sin(v * 9.0 - TIME * 5.0) * 0.5;
	float n = gn(vec2(UV.x * 14.0 + kay, v * 17.0 - TIME * 11.0), 14.0);
	float n2 = gn(vec2(UV.x * 30.0 + kay * 2.0, v * 44.0 - TIME * 26.0), 30.0);
	float doku = n * 0.5 + n2 * 0.5;
	// asagida akis iplik iplik ayrilir
	float kop = -0.02 + smoothstep(0.1, 1.0, v) * 0.46;
	float k = smoothstep(kop - 0.06, kop + 0.08, doku);
	float ucu = v + (doku - 0.5) * 0.22;
	k *= step(ucu, bas) * step(son, ucu);
	if (k < 0.02) { discard; }
	float yuz = abs(dot(normalize(NORMAL), VIEW));
	k *= smoothstep(0.0, 0.4, yuz + (doku - 0.5) * 0.8);      // kenari sert levha degil, sacakli
	vec3 koyu = vec3(0.15, 0.075, 0.02);
	vec3 acik = vec3(0.62, 0.40, 0.14);
	float isi = clamp(doku * 1.15 - 0.15 + pow(1.0 - yuz, 2.0) * 0.45, 0.0, 1.0);
	ALBEDO = mix(koyu, acik, isi);
	EMISSION = mix(vec3(0.10, 0.042, 0.008), vec3(0.85, 0.46, 0.13), isi * isi) * 0.85;
	ROUGHNESS = 0.6;
	ALPHA = k * mix(0.96, 0.8, v);
}
"""
	return _akis_sh


# ---------------------------------------------------------------- yanan saldıranlar

## Yağın döküldüğü yerde yananın doğacağı boş nokta: korkuluğun, sur dibinin içinde ve bir başkasının (ötekinin de yanan)
## üstünde değil. Eskiden rastgele yerde doğup korkuluk taşının içinde ya da yanındakinin içinde duruyordu (VISAUDIT).
## gizli: yalnız oyuncunun o an görmediği yer.
func _burn_spot(to: Vector3, lat: Vector3, away: Vector3, gizli := false) -> Vector3:
	for i in 12:
		var p := to + lat * rng.randf_range(-1.6, 1.6) + away * rng.randf_range(-0.4, 1.2)
		var fy := Unclip.floor_y(self, p, 1.0, 1.6)
		if is_nan(fy):
			continue          # altında zemin yok (suya, gemi bordasının dışına): orada yanan adam doğmaz
		p.y = fy
		if not Unclip.in_solid(self, p, 0.2) and not _taken(p) and not (gizli and DEVIR.yer_goruluyor(self, p)):
			return p
	return Vector3.INF      # boş yer yok: bu döküşte yanan çıkmaz


## SUR DİBİNE KOŞANLAR: yanacak adam yağdan önce oradadır. Döküşten sonra oyuncunun görmediği bir yerden sur boyunca koşar,
## dipte bekler, sonraki döküşte tutuşur (_stream). Uzun süre dökülmezse geldiği yere döner, görülmediği an kalkar.
const DEVIR := preload("res://scripts/combat/devir.gd")
const KarePayi := preload("res://scripts/veri/kare_payi.gd")
const DIP_BEKLE := 25.0
const DIP_HIZ := 3.6
var _dip: Array = []      # {s, bas, hedef, hal: gel | bekle | git, t, bak}

func _dip_cagir(to: Vector3, lat: Vector3, away: Vector3, en_cok: int) -> void:
	if not is_inside_tree() or _dip.filter(func(e: Dictionary) -> bool: return (e["hedef"] as Vector3).distance_to(to) < 4.0).size() >= en_cok:
		return
	var yer := _burn_spot(to, lat, away)
	if not yer.is_finite():
		return
	# Yer araması 300'den çok çarpışma sorgusu: karelere bölünür. O arada yer dolduysa ya da oyuncu bakıyorsa bu sefer gelmez
	var pay := KarePayi.new()
	var bas: Vector3 = await _dip_bas(yer, lat, away, pay)
	if not bas.is_finite() or not is_inside_tree():
		return
	await pay.nefes()
	if not is_inside_tree() or DEVIR.yer_goruluyor(self, bas) or _taken(bas):
		return
	var s := Soldier.new(Crowd.OTT_COATS[rng.randi() % Crowd.OTT_COATS.size()], "stand", "bork" if rng.randf() < 0.6 else "turban")
	for m: String in ["no_talk", "no_audit", "no_rally"]:
		s.set_meta(m, true)
	add_child(s)
	s.global_position = bas
	s.rotation.y = atan2(yer.x - bas.x, yer.z - bas.z)
	_dip.append({"s": s, "bas": bas, "hedef": yer, "hal": "gel", "t": 0.0, "bak": 0.0, "yuz": atan2(-away.x, -away.z)})


## Koşunun başı: sur boyunca 6-20 m yanda, görülmeyen, sur dibine düz ve engelsiz yolu olan yer
func _dip_bas(yer: Vector3, lat: Vector3, away: Vector3, pay: KarePayi) -> Vector3:
	for i in 14:
		if pay.doldu():
			await pay.nefes()
			if not is_inside_tree():
				return Vector3.INF
		var p := yer + lat * rng.randf_range(6.0, 20.0) * (1.0 if i % 2 == 0 else -1.0) + away * rng.randf_range(0.0, 1.0)
		var fy := Unclip.floor_y(self, p, 1.0, 1.6)
		if is_nan(fy):
			continue
		p.y = fy
		if DEVIR.yer_goruluyor(self, p) or _taken(p):
			continue
		var n := ceili(p.distance_to(yer) / 0.8)
		var y := yer.y
		var acik := true
		for k in range(1, n + 1):
			if pay.doldu():
				await pay.nefes()
				if not is_inside_tree():
					return Vector3.INF
			var q := yer.lerp(p, float(k) / n)
			var qy := Unclip.floor_y(self, Vector3(q.x, y, q.z), 0.8, 0.8)
			if is_nan(qy) or absf(qy - y) > 0.6 or Unclip.in_solid(self, Vector3(q.x, qy, q.z), 0.24):
				acik = false
				break
			y = qy
		if acik:
			return p
	return Vector3.INF


func _dip_yurut(delta: float) -> void:
	for e: Dictionary in _dip.duplicate():
		var s: Soldier = e["s"]
		if not is_instance_valid(s):
			_dip.erase(e)
			continue
		e["t"] = float(e["t"]) + delta
		if e["hal"] == "bekle":
			s.rotation.y = lerp_angle(s.rotation.y, e["yuz"], minf(1.0, delta * 6.0))
			if float(e["t"]) > DIP_BEKLE:
				e["hal"] = "git"
				e["t"] = 0.0
			continue
		var g := s.global_position
		var v: Vector3 = (e["hedef"] if e["hal"] == "gel" else e["bas"]) - g
		v.y = 0.0
		e["bak"] = float(e["bak"]) - delta
		if e["hal"] == "git" and float(e["bak"]) <= 0.0:
			e["bak"] = 0.3
			if not DEVIR.goruluyor(s):
				_dip.erase(e)
				s.queue_free()
				continue
		if v.length() < 0.2:
			if e["hal"] == "gel":
				e["hal"] = "bekle"
				e["t"] = 0.0
			continue
		if e["hal"] == "gel" and float(e["t"]) > 14.0:      # önü kapandı, varamadı
			e["hal"] = "git"
			e["t"] = 0.0
			continue
		var p := g + v.normalized() * minf(DIP_HIZ * delta, v.length())
		if _dip_dolu(s, p):
			continue
		var fy := Unclip.floor_y(s, Vector3(p.x, g.y, p.z), 1.0, 1.6)
		s.global_position = Vector3(p.x, g.y if is_nan(fy) else fy, p.z)
		s.rotation.y = lerp_angle(s.rotation.y, atan2(v.x, v.z), minf(1.0, delta * 8.0))


## Adımının ucunda ona yaklaştığı biri var mı (koşan öndekinin içine girmez, bekler)
func _dip_dolu(s: Soldier, p: Vector3) -> bool:
	for g: String in ["soldiers", "persons"]:
		for n in get_tree().get_nodes_in_group(g):
			var o := n as Node3D
			if o == null or o == s:
				continue
			var q := o.global_position
			var d := (q.x - p.x) * (q.x - p.x) + (q.z - p.z) * (q.z - p.z)
			if d < 0.42 and absf(q.y - p.y) < 0.9 and o.is_visible_in_tree() \
					and d < (q.x - s.global_position.x) * (q.x - s.global_position.x) + (q.z - s.global_position.z) * (q.z - s.global_position.z):
				return true
	return false


func _taken(p: Vector3) -> bool:
	for g: String in ["persons", "soldiers"]:
		for n in get_tree().get_nodes_in_group(g):
			var o := n as Node3D
			if o and o.is_visible_in_tree() and absf(o.global_position.y - p.y) < 0.9 \
					and Vector2(o.global_position.x - p.x, o.global_position.z - p.z).length() < 0.7:
				return true
	return false


## Yanan saldıran: gerçek asker modeli; alevler içinde çırpınarak sur dibinden geri (away: surdan dışarı; kara surlarında
## +Z) kaçar, düşer, alev söner. v0.91: yön hep +Z'ydi; Haliç surunda (38o) adam surun içine koşuyordu (WALKTHRU).
## duran: sur dibine koşup gelmiş olan (_dip); yeni kişi kurulmaz, o tutuşur.
func burn(pos: Vector3, coat := Color(0, 0, 0, 0), away := Vector3(0, 0, 1), duran: Soldier = null) -> Soldier:
	if duran != null:
		return _tutustur(duran, away)
	var c: Color = coat if coat.a > 0.0 else Crowd.OTT_COATS[rng.randi() % Crowd.OTT_COATS.size()]
	var s := Soldier.new(c, "stand", "bork" if rng.randf() < 0.6 else "turban")
	s.set_meta("no_talk", true)
	# Alevler içinde iki saniyelik kaçış: korkuluğu, birbirini sıyırarak geçerler; kalabalık denetimi saymaz (yine de doğduğu
	# yer boş seçilir, kaçarken katıya girmez, birbirinden uzaklaşır: _burn_spot, _update_burning)
	s.set_meta("no_audit", true)
	# Başka birinin (öteki yananın) üstünde doğmasın: yana kayar
	for i in 6:
		if not is_inside_tree() or not _taken(global_transform * pos):
			break
		pos += Vector3(rng.randf_range(-0.9, 0.9), 0, rng.randf_range(-0.9, 0.9))
	s.position = pos
	s.rotation.y = rng.randf_range(-0.6, 0.6)
	add_child(s)
	# Döküldüğü yerin görünen zeminine basar (hedef noktası sur dibinin 0,4 m üstündeydi: ilk karelerde havada doğuyordu)
	var fy := Unclip.floor_y(s, s.global_position, 1.0, 1.6)
	if not is_nan(fy):
		s.global_position.y = fy
	return _tutustur(s, away)


func _tutustur(s: Soldier, away: Vector3) -> Soldier:
	var flames: Array = []
	# Alevler: kameraya dönen yumuşak alev (Flame; eskiden ışıyan turuncu altıgen prizmalar: KUTU, 26'da havada turuncu
	# prizma kümesi). Aynı ölçüler (yarıçap, boy, gövde boyunca yükseklik).
	for k in 5:
		flames.append(Flame.blaze(s, rng.randf_range(0.14, 0.26), rng.randf_range(0.5, 0.9), Vector3(rng.randf_range(-0.2, 0.2), 0.6 + k * 0.28, rng.randf_range(-0.15, 0.15))))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 1.2, 0)
	light.light_color = Color("ff8a30")
	light.light_energy = 2.4
	light.omni_range = 7.0
	s.add_child(light)
	burning.append({"node": s, "flames": flames, "light": light, "t": 0.0,
		"dir": (away + away.cross(Vector3.UP) * rng.randf_range(-0.4, 0.4)).normalized(), "speed": rng.randf_range(2.4, 3.6)})
	Audio.sfx_at("crowd_gasp", s, -9.0, rng.randf_range(0.8, 1.2))
	return s


## Kaçanın önünde (gövde hizasında) sur ya da kule varsa yüzü boyunca kayar, yönü de öyle kalır: yön surdan dışarı ama
## yanlara savrulur; 26o'da kazanın yanındaki kulenin yan yüzüne koşup içinden geçiyordu (CI'da WALKTHRU).
func _slide(s: Node3D, b: Dictionary, step: Vector3) -> Vector3:
	if step.length() < 0.0001:
		return step
	# Diz ve göğüs hizasında: alçak korkuluk (38o güvertesinin parmaklığı) tek ışının altında kalıyordu
	var h := {}
	for hy: float in [0.7, 1.3]:
		var a := s.global_position + Vector3(0, hy, 0)
		var q := PhysicsRayQueryParameters3D.create(a, a + step + step.normalized() * 0.35, 1)
		h = s.get_world_3d().direct_space_state.intersect_ray(q)
		if not h.is_empty() and h["collider"] is StaticBody3D and Unclip.visible_body(h["collider"]):
			break
		h = {}
	if h.is_empty():
		return step
	var n: Vector3 = h["normal"]
	n.y = 0.0
	if n.length() < 0.1:
		return step
	n = n.normalized()
	var along := step - n * step.dot(n)
	if along.length() < step.length() * 0.2:
		along = step - n * step.dot(n) * 2.0      # tam karşıdan: geri döner
	b["dir"] = along.normalized()
	return along


const CESET := 7

func _update_burning(delta: float) -> void:
	for b: Dictionary in burning.duplicate():
		var s: Soldier = b["node"]
		if not is_instance_valid(s):
			burning.erase(b)
			continue
		b["t"] = float(b["t"]) + delta
		var t: float = b["t"]
		for f: Node3D in b["flames"]:
			if is_instance_valid(f):
				f.scale = Vector3.ONE * (0.8 + absf(sin(_t * 14.0 + f.position.y * 5.0)) * 0.5) * clampf(1.0 - (t - 3.2) / 2.0, 0.0, 1.0)
		(b["light"] as OmniLight3D).light_energy = 2.4 * clampf(1.0 - (t - 3.2) / 2.0, 0.0, 1.0) * (0.8 + randf() * 0.4)
		if t < 2.2:
			# Kaçar: kollar havada, yalpalar; zemini izler (hendeğe iner, korkuluğun üstünden atlar)
			var cur := s.global_position.y
			var was := s.position
			s.position += _slide(s, b, (b["dir"] as Vector3) * float(b["speed"]) * delta)
			# Korkuluğun, kulenin içine girmez: adımı geri alır, yönü yana kırar (ışınlar dizin üstünde kalan alçak
			# taşları kaçırıyordu)
			if Unclip.in_solid(s, s.global_position, 0.15) and not Unclip.in_solid(s, global_transform * was, 0.15):
				s.position = was
				b["dir"] = (b["dir"] as Vector3).rotated(Vector3.UP, PI * 0.5 * (1.0 if rng.randf() < 0.5 else -1.0))
			# Sur dibinden hendeğe atlarken duvarın yüzüne sürtünüyordu: yüzden biraz açılır; açılamazsa geri durur
			for k in 3:
				if not Unclip.in_solid(s, s.global_position, 0.16):
					break
				s.position += (b["dir"] as Vector3) * 0.1
			if Unclip.in_solid(s, s.global_position, 0.16):
				s.position = was
			# Öteki yananla aynı yere koşmasın: yakınındaysa ondan uzağa döner
			for o: Dictionary in burning:
				var on: Node3D = o["node"]
				if o == b or not is_instance_valid(on):
					continue
				var d := s.position - on.position
				d.y = 0.0
				if d.length() < 0.7:
					s.position = was
					b["dir"] = (d.normalized() if d.length() > 0.01 else (b["dir"] as Vector3).rotated(Vector3.UP, 1.2))
					break
			var gp := s.global_position
			var gy := Assault.ground_y(gp.x, gp.z)
			# Görünen zemine basar (hendeğin kenarında ground_y eğrisi görünen dikey düşüşün üstünde havada kalıyordu); önce
			# bulunduğu yükseklikten aranır: gemi güvertesinde (38o) ground_y deniz düzeyidir, adam güverteye gömülüyordu
			var fy := Unclip.floor_y(s, Vector3(gp.x, maxf(cur, gy), gp.z), 1.0, 1.6)
			if is_nan(fy):
				fy = Unclip.floor_y(s, Vector3(gp.x, gy, gp.z), 1.0, 1.6)
			s.global_position.y = gy if is_nan(fy) else fy
			s.rotation.z = sin(t * 11.0) * 0.18
			if s.rig:
				s.rig.lock = 1
				s.rig.arm_l.rotation.x = -2.4 + sin(t * 16.0) * 0.5
				s.rig.arm_r.rotation.x = -2.4 + cos(t * 15.0) * 0.5
		elif t < 2.8:
			# Yüzüstü düşer
			s.rotation.x = lerpf(s.rotation.x, 1.45, clampf(delta * 6.0, 0.0, 1.0))
			var gy := Assault.ground_y(s.global_position.x, s.global_position.z)
			var fy := Unclip.floor_y(s, Vector3(s.global_position.x, gy, s.global_position.z), 1.0, 1.6)
			# Düştüğü görünen zemin: yüzüstü yatan gövdenin kökü zeminin 0,15 üstündedir; düşmeye başlarken (henüz dik)
			# ayaklar zemindedir (eskiden baştan 0,15 yukarı çekiliyordu: hendek dibinde havada başlıyordu)
			gy = (gy if is_nan(fy) else fy) + 0.15 * clampf(s.rotation.x / 1.45, 0.0, 1.0)
			# Yüksekteki zemine (korkuluk, basamak) hemen basar, alçaktakine yavaşça iner (yere gömülmesin)
			s.global_position.y = gy if gy > s.global_position.y else lerpf(s.global_position.y, gy, clampf(delta * 6.0, 0.0, 1.0))
		elif t > 9.0:
			# Yatan ceset göz önünde yok olmaz: oyuncu görmüyorsa ya da uzaksa kalkar. En çok CESET tanesi kalır; fazlasında en
			# eskisi yavaşça toprağa gömülür.
			(b["light"] as OmniLight3D).visible = false
			var kam := get_viewport().get_camera_3d()
			var gor := kam != null and kam.global_position.distance_to(s.global_position) < 60.0 \
					and (_is_kadrajda(kam, s.global_position) or _is_kadrajda(kam, s.global_transform * Vector3(0, 1.7, 0)))
			if gor and (b.has("batma") or burning.size() > CESET and burning[0] == b):
				b["batma"] = float(b.get("batma", 0.0)) + delta
				s.global_position.y -= delta * 0.12
			if not gor or float(b.get("batma", 0.0)) > 4.0:
				burning.erase(b)
				s.queue_free()


# ---------------------------------------------------------------- onarım ekibi

## Depo (a) ile gedik (b) arasında taşıyanlar: sepetle toprak, fıçı, kalas. n kişi, yan yana şeritlerde.
func add_carriers(a: Vector3, b: Vector3, n: int, seed := 0) -> void:
	var kinds := ["earth", "barrel", "plank", "earth", "earth", "barrel"]
	for i in n:
		var p := Person.new({"coat": [Color("6a5040"), Color("5a6a7a"), Color("7a4a3a"), Color("4a4a3a"), Color("6a5a48")][i % 5],
			"pants": Color("3a3028"), "hat": "helm" if i % 3 == 0 else "none", "mustache": i % 2 == 0, "beard": i % 3 == 1,
			"hair": [Color("3a2a1e"), Color("5a4a3a")][i % 2], "n": seed + i})
		# G25b: kadro modeli tipi. W19: kalas taşıyan sırt yükü olmayan bir modelden (hamalın sırtındaki çanta rulosu
		# omuz kalasını yüz hizasına kaldırıyordu; kalas omuzda, çanta sırtta birlikte taşınmaz)
		p.set_meta("gderi_tip", "biz_erkek" if kinds[i % kinds.size()] == "plank" else ("biz_asker" if i % 3 == 0 else "biz_isci"))
		p.set_meta("no_talk", true)
		p.set_meta("garrison", true)
		add_child(p)
		p.carry(kinds[i % kinds.size()])
		# Her taşıyıcının kendi şeridi, hepsi aynı hızda: birbirinin içinden geçmez
		var off := Vector3((i - (n - 1) * 0.5) * 1.3, 0, 0)
		crew.append({"node": p, "a": a + off, "b": b + off * 0.8, "t": float(i) / n, "speed": 0.048})
		p.position = _crew_pos(crew[-1], float(i) / n)      # ilk karede şeridinde (başlangıçta hepsi aynı noktada durmasın)


## Şeritteki bir taşıyıcının yerine bölüme özel biri geçer (20'de dost Niko): şeridi ve evresi aynı kalır.
func swap_carrier(i: int, p: Person, kind := "barrel") -> Person:
	if i < 0 or i >= crew.size():
		return null
	var c: Dictionary = crew[i]
	var old: Node3D = c["node"]
	p.set_meta("no_talk", true)
	p.set_meta("garrison", true)
	add_child(p)
	p.position = old.position
	p.visible = old.visible
	p.carry(kind)
	old.queue_free()
	c["node"] = p
	return p


## Aşama yükselince kurulan katı (kutular: dünya AABB'leri; SurSetSahne._kutudan_cikar verir) taşıyıcıların şeridini keser:
## şeritlerin teslim ucu gediğin önünde (çitin 2,25 m ötesinde), aşama 4'ün kazık çiti ise aradan geçer. Her şerit katının
## önünde biter (kmax: _crew_pos o noktada durur, taşıyıcı orada teslim edip döner). Katının içinde ya da ötesinde kalan
## taşıyıcı (çit tam o anda onun üstüne/önüne kuruldu) şeridinin depo yanına alınır: aynı karede beliren çitin arkasında
## kaybolur, depoda (en az 1,6 m ötede; yürüyüş denetimi bunu ışınlanma sayar) yeni yükle görünür.
## Bölüm 20 =late: çit teslim yerindeki taşıyıcının üstüne kuruluyordu (VISAUDIT insolid … Ahsap_GedikCit_Carp); ilk
## düzeltme taşıyıcıyı şeritte depoya doğru çekiyordu, çitin ötesindeki çitin içinden geçmiş oldu (=idle, WALKTHRU).
## Kaç taşıyıcının yerinin değiştiğini döndürür.
func katidan_cikar(kutular: Array) -> int:
	var icinde := func(g: Vector3) -> bool:
		for k: AABB in kutular:
			if g.x > k.position.x - 0.35 and g.x < k.end.x + 0.35 and g.z > k.position.z - 0.35 and g.z < k.end.z + 0.35 \
					and g.y > k.position.y - 1.9 and g.y < k.end.y:
				return true
		return false
	var n := 0
	for c: Dictionary in crew:
		# Şeridin katıya ilk değdiği yerin biraz önü (0 depo … 1 teslim ucu)
		var kmax := 1.0
		var k := 0.0
		while k <= 1.0:
			var at := (c["a"] as Vector3).lerp(c["b"], k)
			at.y = _ry(at.x, at.z)
			if icinde.call(global_transform * at):
				kmax = maxf(0.0, k - 0.02)
				break
			k += 0.01
		c["kmax"] = kmax
		var p: Node3D = c["node"]
		if not is_instance_valid(p) or not p.is_inside_tree():
			continue
		var ph0: float = c["t"]
		var k0 := smoothstep(0.0, 0.45, ph0) if ph0 < 0.5 else 1.0 - smoothstep(0.55, 1.0, ph0)
		if k0 <= kmax and not icinde.call(p.global_position):
			continue      # katının önünde: şeridi kısaldı, yeri değişmez
		# Depo yanında, şimdiki yerinden en az 1,6 m ötede, katının dışında ve kimsenin içinde olmayan ilk yer (yeni yolculuğun
		# başı: depodan çıkar); bulunamazsa depo
		var yer := 0.0
		var ph := 0.0
		while ph < 0.45:
			var at := _crew_pos(c, ph)
			var g := global_transform * at
			if g.distance_to(p.global_position) > 1.6 and not icinde.call(g) and not Unclip.crowded(p, g, 0.45):
				yer = ph
				break
			ph += 0.01
		c["t"] = yer
		c["off"] = Vector3.ZERO
		p.position = _crew_pos(c, yer)
		n += 1
	return n


## W20 FX-E (3. tur, #3c): hamallar GERÇEK işe vurur. Çürütücü 2 (20): "tokmak bel hizasında boşluğa, balta göğsün önünde havaya
## vuruyor". Tokmaklı, önündeki kazık sırasının ortadakini çakar; baltalı, iki kütük takozun üstündeki tomruğu yontar (onaylı
## modeller: esya_kalas, edirne_kutuk_tabure, edirne_yontma_kutugu; Edirne avlusundaki yontma tezgâhıyla aynı kuruluş). Vuruş
## noktası Person.is_hedefi → Rig._vurus. GDERI_FX3E0=1 / GDERI_FX3EHAMAL0=1: işsiz salınım
static var FX3E_HAMAL := not OS.has_environment("GDERI_FX3E0") and not OS.has_environment("GDERI_FX3EHAMAL0")
const BALTA_SAP := 0.4         # balta sapının önkola dikten sapması (rad)
const TOKMAK_SAP := 0.7        # tokmak: vuruşta sap yataya yakın (9°), baş düz iner (0'da sap 42° yukarı, başın kenarı değiyordu)
const IS_BOY := 0.82          # barikatta vurulabilecek en yüksek üst yüz (m)
const SAP_DON := -0.3           # aletin sapı çevresinde dönüşü: kol dışa açıkken yüzü / ağzı işe düz iner (yüz sapması 18-20° -> 8-9°)
# W20 FX-E onarım: dik duran işçinin (Rig.FX3E_DIK) omzu 10 cm geride: iş o kadar yakında
static var DIK_PAY := 0.1 if Rig.FX3E_DIK else 0.0
static var KAZIK := Vector3(0.46, 0.75, 0.73 - DIK_PAY)     # çakılan kazığın tepesi (kişinin yereli)
const KAZIK_EN := Vector2(0.12, 0.1)
static var TOMRUK := Vector3(0.45, 0.76, 0.84 - DIK_PAY)      # tomruğun üstündeki vuruş yeri (kişinin yereli; eğimi Rig.VURUS_EGIM)

var _is := {}      # işçi (Person) -> {"alet", "yaw" (kuruluş yönü), "at" (iş yerinin kurulduğu yeri), "n" (parçalar), "is" (vuruş noktası xz)}
var _is_t := 0.0
var _is_kure: SphereShape3D = null

## İşin parçaları (kök: kişinin durduğu yer, kişinin yönü; parçalar yerel zeminde y 0)
static func is_yeri(alet: String) -> Node3D:
	var n := Node3D.new()
	n.name = "IsYeri"
	if alet == "mallet":
		# Kazık sırası: çakılmış iki komşu, ortada çakılan
		for k: Array in [[0.0, KAZIK.y, 0.0], [-0.27, 0.52, 0.05], [0.27, 0.47, -0.03]]:
			var h: float = k[1]
			var c := EsyaModel.kur("esya_kalas", AABB(Vector3(-KAZIK_EN.x * 0.5, -0.12, -KAZIK_EN.y * 0.5),
					Vector3(KAZIK_EN.x, h + 0.12, KAZIK_EN.y)), {"e": [Vector3(0, 0, 1), Vector3(1, 0, 0)], "k": Vector3(1, 1, 1)})
			c.position = Vector3(KAZIK.x + float(k[0]), 0, KAZIK.z + float(k[2]))
			c.rotation.y = float(k[0]) * 0.8
			n.add_child(c)
	else:
		for s: float in [-1.0, 1.0]:
			var t := EsyaModel.kur("edirne/edirne_kutuk_tabure", AABB(Vector3(-0.2, -0.03, -0.2), Vector3(0.4, 0.38, 0.4)), {"k": Vector3(1, 1, 1)})
			t.position = Vector3(TOMRUK.x + s * 0.27, 0, TOMRUK.z)
			t.rotation.y = s * 0.9
			n.add_child(t)
		var k := EsyaModel.kur("edirne/edirne_yontma_kutugu", AABB(Vector3(-0.5, 0.34, -0.2), Vector3(1.0, TOMRUK.y - 0.34, 0.4)),
				{"e": [Vector3(0, 0, 1), Vector3(0, 1, 0)], "k": Vector3(1, 1, 1)})
		k.position = Vector3(TOMRUK.x, 0, TOMRUK.z)
		n.add_child(k)
	n.set_meta("is_alet", alet)
	return n


## Vuruş noktası (iş düğümünün yereli): parçanın zemine oturmuş üst yüzü
static func is_ustu(n: Node3D) -> Vector3:
	if n.has_meta("is_ust"):
		return n.get_meta("is_ust")
	var tokmak := str(n.get_meta("is_alet", "")) == "mallet"
	var h := KAZIK if tokmak else TOMRUK
	var c := n.get_child(0 if tokmak else 2) as Node3D
	return Vector3(h.x, h.y + c.position.y, h.z)


## Gedikte çalışanlar: kazık çakanlar ve taş dizenler (yerinde; iş hareketi).
func add_builders(site: Vector3, n: int, seed := 0) -> void:
	for i in n:
		var p := Person.new({"coat": [Color("5a4a3a"), Color("6a5a48"), Color("4a3a2e")][i % 3], "pants": Color("3a3028"),
			"hat": "none", "mustache": true, "beard": i % 2 == 0, "apron": Color("5a4a36"), "n": seed + 40 + i})
		p.set_meta("gderi_tip", "biz_isci")      # G25b: kadro modeli tipi
		p.set_meta("no_talk", true)
		p.set_meta("garrison", true)
		var x := (-1.0 if i % 2 == 0 else 1.0) * (2.4 + (i / 2) * 1.2)
		p.position = site + Vector3(x, 0, -0.6 - (i / 2) * 0.5)
		p.position.y = _ry(p.position.x, p.position.z)
		p.rotation.y = -signf(x) * 0.5
		add_child(p)
		builders.append(p)
		p.set_activity(["hammer", "chop"][i % 2])
		# Elde iş aleti (yayma P6): kazık çakan tokmakla, taş yontan baltayla (boş elle havayı dövüyorlardı)
		p.give_tool(["mallet", "axe"][i % 2], {"sap_aci": [TOKMAK_SAP, BALTA_SAP][i % 2], "sap_don": SAP_DON}
				if FX3E_HAMAL else {})
		if FX3E_HAMAL and EsyaModel.acik():
			_is[p] = {"alet": ["mallet", "axe"][i % 2], "yaw": p.rotation.y, "n": null, "at": p.position}
	if not _is.is_empty():
		_is_kur_hepsi()


## İş yerleri katılar yerine oturunca kurulur (fizik uzayı ilk karede boş)
func _is_kur_hepsi() -> void:
	if not is_inside_tree():
		await ready
	await get_tree().physics_frame
	await get_tree().physics_frame
	for p in _is:
		if is_instance_valid(p):
			_is_kur(p)


## Nokta (yerel) bir katının içinde / dibinde mi (iş parçaları diz ile bel arasında: iki boyda küre)
func _is_kati(w: Vector3, r: float, boylar: Array = [0.36, 0.8]) -> bool:
	if _is_kure == null:
		_is_kure = SphereShape3D.new()
	_is_kure.radius = r
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _is_kure
	q.collision_mask = 1
	for y: float in boylar:
		q.transform = Transform3D(Basis(), global_transform * (w + Vector3(0, y, 0)))
		for h in get_world_3d().direct_space_state.intersect_shape(q, 6):
			if h["collider"] is StaticBody3D:      # setin çarpışma kutuları (…_Carp) ayrı gövdedir: görünür ağı aranmaz
				return true
	return false


## o ile w arasında (diz ve bel boyunda) katı var mı: çarpışma ağının içinde kalan nokta küreyle görünmez
func _is_arada(o: Vector3, w: Vector3) -> bool:
	for y: float in [0.36, 0.8]:
		var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
				global_transform * (o + Vector3(0, y, 0)), global_transform * (w + Vector3(0, y, 0)), 1))
		if not h.is_empty() and h["collider"] is StaticBody3D:
			return true
	return false


## Taşıyıcı şeritlerine en yakın yatay uzaklık (yerel)
func _is_serit(w: Vector3) -> float:
	var en := INF
	for c: Dictionary in crew:
		var a: Vector3 = c["a"]
		var b: Vector3 = c["b"]
		var q := Vector2(w.x, w.z)
		en = minf(en, Geometry2D.get_closest_point_to_segment(q, Vector2(a.x, a.z), Vector2(b.x, b.z)).distance_to(q))
	return en


## o yerinde b yönüyle duran p'nin iş parçalarının yeri dolu mu: katı, taşıyıcı şeridi, dik zemin, ayakta biri, öbür iş
func _is_engel(p: Node3D, o: Vector3, b: Basis, h: Vector3, yari: float, kisi := true) -> bool:
	for s: float in [0.0, -1.0, 1.0]:
		var w := o + b * Vector3(h.x + s * yari, 0, h.z)
		w.y = _ry(w.x, w.z)
		# Vurulan parça işçiden 8 cm'den alçakta duramaz: kol dümdüz uzansa da yetişmez (20: 16 cm alçakta tokmak kazığın 4,8 cm uzağında)
		# 15 cm'den yüksekte de: kazığın tepesi göğse gelir, alet üstten inemez (20: 20 cm yüksekte 2,1 cm uzakta)
		if w.y - o.y > (0.15 if s == 0.0 else 0.22) or w.y - o.y < (-0.08 if s == 0.0 else -0.22) or _is_serit(w) < 0.42 or _is_kati(w, 0.14) or _is_arada(o, w):
			return true
		if kisi and Unclip.crowded(p, global_transform * w, 0.5):
			return true
		for q in _is:
			if kisi and q != p and is_instance_valid(_is[q]["n"]) and Vector2(w.x, w.z).distance_to(_is[q]["is"]) < 0.75:
				return true
	return false


## İşçinin iş yerini kurar. Kök (oyunda ölçüldü, 20/22/26/0): işçiler barikatın dibinde ona dönük duruyor (önlerinde 0,2–0,8 m);
## parçalar fıçı sırasının içinde kalıyordu (tokmak görünmeyen kazığa iniyordu). En az dönen / kayan yer aranır: kazık sırası ya da
## tomruk katıların, taşıyıcı şeridinin, ayakta birinin ve öbür işin dışında. Yer yoksa kazık önündeki barikatın üstüne çakılır
## (toprak dolu fıçılar). kay false: kişi yerinden kaymaz (yalnız döner)
func _is_kur(p: Person, kay := true) -> void:
	var d: Dictionary = _is[p]
	var tokmak: bool = d["alet"] == "mallet"
	var h := KAZIK if tokmak else TOMRUK
	var yari := 0.3 if tokmak else 0.48
	if is_instance_valid(d["n"]):
		(d["n"] as Node).queue_free()
		d["n"] = null
	var o0 := p.position
	var serit0 := _is_serit(o0)
	var yaw0: float = d["yaw"]
	var kv := [Vector3.ZERO]
	if kay:
		for r: float in [0.3, 0.6, 0.9, 1.2]:
			for k in 8:
				kv.append(Vector3(cos(k * PI / 4.0), 0, sin(k * PI / 4.0)) * r)
	var bul := _is_ara(p, kv, o0, yaw0, serit0, h, yari, kay)
	if FX3E_ZEMIN and FX3E_UZAK and kay and not d.has("arandi") and bul[0] < INF and bul[0] > 1.5:
		# Yakındaki tek yer eğimli ya da taşlık: ilk kurulumda (görülmeden) daha uzaktaki düz yer de denenir
		var uz := _is_ara(p, kv_uzak().slice(0, 48), o0, yaw0, serit0, h, yari, kay)
		if uz[0] < bul[0]:
			bul = uz
	if FX3E_YENIDEN and kay and bul[0] == INF:
		# G38 (A6): moloz eğrisinin yamacında 30 cm'lik sekiz yönlü ızgara düz yeri atlıyordu (22'nin ilk tokmakçısı): sık halkalar
		var sik := []
		for r: float in [0.15, 0.25, 0.35, 0.45, 0.6]:
			for k in 16:
				sik.append(Vector3(cos(k * PI / 8.0), 0, sin(k * PI / 8.0)) * r)
		bul = _is_ara(p, sik, o0, yaw0, serit0, h, yari, kay)
	var en: float = bul[0]
	p.position = bul[1]
	p.rotation.y = bul[2]
	d["at"] = bul[1]
	var n: Node3D
	if en == INF:
		var onu := _is_onu(p)
		if _is_kam == null or d.get("bos") != onu:
			n = _is_barikat(p, h)
			if n == null:
				d["bos"] = onu
		if n == null and FX3E_UZAK and kay and not d.has("arandi"):
			bul = _is_ara(p, kv_uzak(), o0, yaw0, serit0, h, yari, kay)
			en = bul[0]
			p.position = bul[1]
			p.rotation.y = bul[2]
			d["at"] = bul[1]
	d["arandi"] = true
	if en < INF:
		n = is_yeri(d["alet"])
		add_child(n)
		n.transform = p.transform
		for c in n.get_children():
			# Her parça kendi yerinde zemine oturur (hendek kenarı eğimli)
			var w := n.transform * Vector3((c as Node3D).position.x, 0, (c as Node3D).position.z)
			(c as Node3D).position.y += _ry(w.x, w.z) - p.position.y
	elif n == null:
		_is_bekle(p, kv + (kv.slice(1).map(func(v: Vector3): return v * 1.5).filter(func(v: Vector3): return v.length() < 0.5)
				if kay else []))      # 0,45 m halkası da
		d["at"] = p.position
	if FX3E_ZEMIN:
		_is_zemin(p)
	d["n"] = n
	d["yerde"] = en < INF
	d["is"] = Vector2.INF
	p.rig.is_dinlen = n == null      # vuracak yeri yok: alet elinde bekler (havaya vurmaz)
	if n != null:
		# İş başındaki işçi itilmez (20 ve 0 bunu kendisi yazıyordu; 20o'da taşıyıcılar işçiyi adım adım sürüyor, kazığı ardından
		# yer değiştiriyordu: 8 sn'de 32 oynama)
		p.set_meta("no_yield", true)
		var u := n.transform * is_ustu(n)
		d["is"] = Vector2(u.x, u.z)
		p.is_hedefi(global_transform * u)


## W20 FX-E onarım (çürütücü engel: 20 hamal-3 hep dizleri bükük). İşçinin kökünü moloz eğrisi (_ry) koyuyor; bastığı taşların üstü
## orada 5-8 cm yukarıda (20 işçi 0, 8 sn ortalaması: sol 7,8, sağ 4,9 cm). Ayak kodu ayağı taşın üstüne koyuyor, kök alçakta
## kaldığından diz bükülüyordu (45° / 29°; düz yerdeki işçide 17° / 17°). Kök iki ayağın bastığı zeminin alçağına çıkar (inmez);
## yer aranırken iki ayağı aynı düzeyde basan duruş yeğlenir. GDERI_FX3E0=1 / GDERI_FX3EZEMIN0=1: kök moloz eğrisinde
static var FX3E_ZEMIN := not OS.has_environment("GDERI_FX3E0") and not OS.has_environment("GDERI_FX3EZEMIN0")

## Yerel t duruşunda sol / sağ ayağın bastığı çarpışma zemininin t'ye göre yüksekliği. Vuruş duruşunda ayaklar kökün 5-18 cm önünde
## basar (ölçü, dört işçi). Zemin bulunamazsa ya da dikse x = INF
func _is_ayak_zemin(t: Transform3D) -> Vector2:
	var sp := get_world_3d().direct_space_state
	var yuk := Vector2.ZERO
	for i in 2:
		for z: float in [0.02, 0.11, 0.2]:
			var w := global_transform * (t * Vector3(-0.12 if i == 0 else 0.12, 0, z))
			var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(w + Vector3(0, 0.5, 0), w - Vector3(0, 0.3, 0), 1))
			if h.is_empty() or (h["normal"] as Vector3).y < 0.7:
				return Vector2(INF, 0)
			yuk[i] += (h["position"].y - w.y) / 3.0
	return yuk


func _is_zemin(p: Person) -> void:
	var yuk := _is_ayak_zemin(p.transform)
	if yuk.x < INF:
		p.position.y += clampf(minf(yuk.x, yuk.y), 0.0, 0.12)


## W20 FX-E onarım (çürütücü önemli: 22 ve 26'da barikattaki işçiler vurmuyor, alet elde bekliyor): 1,2 m içinde yer, barikatın üstünde
## de erişilen yüzey yoksa işçi ilk kurulumda (daha kimse görmeden) 3,6 m'ye kadar boş yere geçer ve orada çalışır. Sonraki
## kurulumlarda uzağa gitmez (göz önünde sıçramaz). GDERI_FX3E0=1 / GDERI_FX3EUZAK0=1: yalnız 1,2 m
static var FX3E_UZAK := not OS.has_environment("GDERI_FX3E0") and not OS.has_environment("GDERI_FX3EUZAK0")

static var FX3E_YENIDEN := not OS.has_environment("GDERI_FX3E0") and not OS.has_environment("GDERI_FX3EYENIDEN0")

static func kv_uzak() -> Array:
	var kv := []
	for r: float in [1.5, 1.8, 2.1, 2.4, 2.8, 3.2, 3.6]:
		for k in 12:
			kv.append(Vector3(cos(k * PI / 6.0), 0, sin(k * PI / 6.0)) * r)
	return kv


## Yeniden arama sürerken kamera (_is_izle): kadrajdaki yere taşınılmaz. null: kurulum, her yer aranır
var _is_kam: Camera3D = null

## Kişi ile önündeki iş (1,2 m'lik küre, dünya) kadraja giriyor mu
static func _is_kadrajda(kam: Camera3D, w: Vector3) -> bool:
	for d: Plane in kam.get_frustum():
		if d.distance_to(w + Vector3(0, 0.9, 0)) > 1.2:
			return false
	return true


## İş parçalarına yeri olan, en az kayan ve dönen duruş: [bedel (INF: yok), yer, yön]
func _is_ara(p: Person, kv: Array, o0: Vector3, yaw0: float, serit0: float, h: Vector3, yari: float, kay: bool) -> Array:
	var en := INF
	var yer := o0
	var yaw := yaw0
	for v: Vector3 in kv:
		var o := o0 + v
		o.y = _ry(o.x, o.z)
		if v != Vector3.ZERO and _is_kam != null and _is_kadrajda(_is_kam, global_transform * o):
			continue
		if v != Vector3.ZERO and (_is_serit(o) < minf(serit0, 0.95) or _is_kati(o, 0.28) or _is_arada(o0, o)
				or Unclip.crowded(p, global_transform * o, 0.75)):
			continue
		var yol := maxf(0.0, 0.95 - _is_serit(o)) * 3.0 if kay else 0.0      # taşıyıcı şeridinin üstünde kalmaktansa yana geçer
		for k in 16:
			var y := yaw0 + k * TAU / 16.0
			var m := v.length() * 1.2 + absf(wrapf(y - yaw0, -PI, PI)) * 0.2 + yol
			if m >= en:
				continue
			var b := Basis(Vector3.UP, y)
			var orta := o + b * Vector3(h.x, 0, h.z)
			m += absf(_ry(orta.x, orta.z) - o.y) * 1.5
			if m >= en or _is_engel(p, o, b, h, yari):      # altı ayak ışınından önce: dolu yerde arama tek karede takıyordu
				continue
			if FX3E_ZEMIN:
				# 1,5 cm'den çok fark bir dizi büker: 5 cm fark ~60 cm yürümeye değer
				var az := _is_ayak_zemin(Transform3D(b, o))
				m += clampf(absf(az.x - az.y) - 0.015, 0.0, 0.1) * 20.0 if az.x < INF else 2.0
			if m < en:
				en = m
				yer = o
				yaw = y
	return [en, yer, yaw]


## Vuracak yeri olmayan işçi elindeki aletle bekler: alet bel boyunda 0,82 m öne uzanır, barikata dönük duranın baltası öndeki
## fıçının içinden geçiyordu (26: başı fıçının kapağından çıkıyor). En az dönen / kayan, aletin yeri açık duruş seçilir. kv: denenecek kaymalar
func _is_bekle(p: Person, kv: Array) -> void:
	var o0 := p.position
	if FX3E_YENIDEN:
		o0.y = _ry(o0.x, o0.z)      # yeniden arayanın kökü bir önceki _is_zemin payıyla her denemede 12 cm yükseliyordu
	var yaw0 := p.rotation.y
	var serit0 := _is_serit(o0)
	var en := INF
	var yer := o0
	var yaw := yaw0
	for v: Vector3 in kv:
		var o := o0 + v
		if v != Vector3.ZERO:
			o.y = _ry(o.x, o.z)
			if _is_kam != null and _is_kadrajda(_is_kam, global_transform * o):
				continue
			if _is_serit(o) < minf(serit0, 0.95) or _is_kati(o, 0.28) or _is_arada(o0, o) or Unclip.crowded(p, global_transform * o, 0.5):
				continue
		# Omuz omuza (0,65 m'den yakın) durmaktansa yarım adım kayar: kolları birbirinin içine giriyordu
		var dar := 1.0 if Unclip.crowded(p, global_transform * o, 0.65) else 0.0
		for k in 32:
			var y := yaw0 + k * TAU / 32.0
			var m := v.length() * 1.2 + absf(wrapf(y - yaw0, -PI, PI)) * 0.2 + dar
			if m < en and _is_alet_acik(p, o, Basis(Vector3.UP, y)):
				en = m
				yer = o
				yaw = y
	p.position = yer
	p.rotation.y = yaw


## o yerinde b yönüyle bekleyen p'nin elindeki aletin yeri boş mu (kişinin yerelinde x 0,24-0,55, y 0,72-1,16, z 0,14-0,82; ölçüldü)
func _is_alet_acik(p: Person, o: Vector3, b: Basis) -> bool:
	# Aleti tutan kolun yanında da kimse durmaz (26: yandaki muhafızın dirseği baltacının üst kolunun içindeydi)
	if Unclip.crowded(p, global_transform * (o + b * Vector3(0.42, 0, 0.05)), 0.47):
		return false
	for z: float in [0.4, 0.62, 0.84]:
		var w := o + b * Vector3(0.4, 0, z)
		if _is_kati(w, 0.18, [0.8, 1.05]) or _is_serit(w) < 0.3 or Unclip.crowded(p, global_transform * w, 0.5):
			return false
	return not _is_arada(o, o + b * Vector3(0.4, 0, 0.84))


## kok'un altındaki görünen ağların o çevresindeki (yatay r, boy alt..ust) üçgenleri, dünyada
func _is_ucgenler(kok: Node, o: Vector3, r: float, alt: float, ust: float) -> PackedVector3Array:
	var en := PackedVector3Array()
	var gz := AABB(Vector3(o.x - r, o.y + alt, o.z - r), Vector3(2.0 * r, ust - alt, 2.0 * r))
	for n in kok.find_children("*", "GeometryInstance3D", true, false):
		var ag: Array = []      # [ağ, dönüşüm]
		if n is MeshInstance3D and (n as MeshInstance3D).is_visible_in_tree():
			ag.append([(n as MeshInstance3D).mesh, (n as MeshInstance3D).global_transform])
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).is_visible_in_tree() and (n as MultiMeshInstance3D).multimesh:
			var mm := (n as MultiMeshInstance3D).multimesh
			for i in (mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count):
				ag.append([mm.mesh, (n as MultiMeshInstance3D).global_transform * mm.get_instance_transform(i)])
		for e: Array in ag:
			if e[0] == null or not gz.intersects((e[1] as Transform3D) * (e[0] as Mesh).get_aabb()):
				continue
			var yz: PackedVector3Array = (e[1] as Transform3D) * (e[0] as Mesh).get_faces()
			for i in range(0, yz.size() - 2, 3):
				if gz.intersects(AABB(yz[i], Vector3.ZERO).expand(yz[i + 1]).expand(yz[i + 2]).grow(0.001)):
					en.append(yz[i])
					en.append(yz[i + 1])
					en.append(yz[i + 2])
	return en


## Aletin vuruş yolu açık mı: üstten inen başın ve yatay gelen sapın yeri (yarı eni 9 cm) görünen hiçbir üçgeni kesmez.
## g: vurulan yer (dünya), y: üst yüzü, on: kişiden işe yatay yön, r: uzaklığı
func _is_yol_acik(uc: PackedVector3Array, g: Vector3, y: float, on: Vector3, r: float) -> bool:
	var yan := on.cross(Vector3.UP).normalized() * 0.09
	var h := Vector3(g.x, y + 0.03, g.z)
	var el := h - on * minf(0.45, r - 0.3) + Vector3(0, 0.1, 0)
	for k: float in [-1.0, 0.0, 1.0]:
		var a := h + yan * k
		for uca: Vector3 in [a + Vector3(0, 0.7, 0), el + yan * k, a + on * 0.1]:
			for i in range(0, uc.size(), 3):
				if Geometry3D.segment_intersects_triangle(a, uca, uc[i], uc[i + 1], uc[i + 2]) != null:
					return false
	return true


## İşçinin duruşu ve çevresindeki katılar (gövdeler, görünen ağ sayısı): yeniden aramada bunlar değişmediyse barikat bir daha
## üçgen üçgen sınanmaz (yanıt aynı; her denemede tek karelik takılmaydı)
func _is_onu(p: Person) -> Array:
	var iz := [p.global_transform]
	var kure := SphereShape3D.new()
	kure.radius = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = kure
	q.collision_mask = 1
	q.transform = Transform3D(Basis(), p.global_position + Vector3(0, 1.3, 0))
	var kokler := {}
	for h in get_world_3d().direct_space_state.intersect_shape(q, 64):
		if h["collider"] is StaticBody3D:
			iz.append(h["rid"])
			kokler[(h["collider"] as Node).get_parent()] = true
	for k: Node in kokler:
		iz.append(k.find_children("*", "GeometryInstance3D", true, false).filter(func(g): return g.is_visible_in_tree()).size())
	return iz


## Önündeki barikatın üstüne çakılan kazık (yer dar): önde-yanda, erişilen boyda GÖRÜNEN ilk üst yüz (setin çarpışma kutusu
## barikatın bütününden kaba: 26'da 1,62 m, öndeki fıçılar bel boyunda). Yoksa null
func _is_barikat(p: Person, h: Vector3) -> Node3D:
	var sp := get_world_3d().direct_space_state
	var o := p.global_position
	var uc := PackedVector3Array()
	var kok: Node = null
	for a: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05]:
		for r: float in ([0.8, 0.7, 0.9, 0.6] if h == KAZIK else [0.95, 0.88, 1.0, 0.8]):      # balta daha uzun
			var yon := Vector3(h.x, 0, KAZIK.z).normalized().rotated(Vector3.UP, a) * (r - DIK_PAY)
			var g := p.global_transform * yon
			var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3(0, 2.2, 0), g + Vector3(0, 0.4, 0), 1))
			if hit.is_empty() or not (hit["collider"] is StaticBody3D):
				continue
			if kok != (hit["collider"] as Node).get_parent():
				kok = (hit["collider"] as Node).get_parent()
				uc = _is_ucgenler(kok, o, 1.2, 0.4, 2.2)
			var boy := -INF
			for i in range(0, uc.size(), 3):
				var q = Geometry3D.segment_intersects_triangle(Vector3(g.x, o.y + 2.2, g.z), Vector3(g.x, o.y + 0.4, g.z), uc[i], uc[i + 1], uc[i + 2])
				if q != null:
					boy = maxf(boy, (q as Vector3).y - o.y)
			if boy < 0.5 or boy > IS_BOY:      # göğüs hizasındaki fıçıya tokmak ancak yandan, sap dikken yetişir
				continue
			if not _is_yol_acik(uc, g, o.y + boy + 0.1, p.global_transform.basis * (yon.normalized()), r - DIK_PAY):
				continue      # iki fıçının arası: alet fıçının içinden geçerdi
			p.rotation.y += a
			var n := Node3D.new()
			n.name = "IsYeri"
			var c := EsyaModel.kur("esya_kalas", AABB(Vector3(-KAZIK_EN.x * 0.5, -0.4, -KAZIK_EN.y * 0.5),
					Vector3(KAZIK_EN.x, 0.4, KAZIK_EN.y)), {"e": [Vector3(0, 0, 1), Vector3(1, 0, 0)], "k": Vector3(1, 1, 1)})
			c.position = Vector3(h.x, 0, KAZIK.z).normalized() * (r - DIK_PAY) + Vector3(0, boy + 0.1, 0)
			n.add_child(c)
			n.set_meta("is_ust", c.position)
			add_child(n)
			n.transform = p.transform
			return n
	return null


## İşçi yerinden ayrıldıysa (replikte görüşten çekilme, itilme) işi yanında yeniden kurulur; 12 cm'den azı sürer (vuruş açıları
## Rig._vurus'ta yeniden çözülür)
func _is_izle(delta: float) -> void:
	if paydos or cekil:
		return
	_is_t += delta
	if _is_t < 0.5:
		return
	_is_t = 0.0
	var arandi := false      # bir karede tek işçi arar
	for p in _is:
		if not is_instance_valid(p):
			continue
		if is_instance_valid(_is[p]["n"]):
			(_is[p]["n"] as Node3D).visible = p.visible and not p.get_parent() is Duelist
		if not p.visible or p.get_parent() is Duelist or not _is[p].has("is") or p.has_meta("isci_yer"):
			continue
		# W22: savrulan ya da düşen işçinin işi yeniden kurulmaz (bölüm 0 patlaması: donma karesinden önce yere geri konuyordu)
		if p.has_meta("no_audit") or (p.rig != null and p.rig.activity == "fall"):
			continue
		var d: Dictionary = _is[p]
		if d["n"] == null and FX3E_YENIDEN and int(d.get("dene", 0)) < 24:
			# G38 (A6: 22'nin ilk tokmakçısı bölüm boyunca vurmadan bekliyordu): ilk kurulumda yer dolu diye işsiz kalan (önünde duran
			# biri, sonradan yüklenen barikat) kamera onu görmezken yeniden arar; görünürken sıçramaz. GDERI_FX3EYENIDEN0=1: eskisi
			var kam := get_viewport().get_camera_3d()
			if kam == null or not _is_kadrajda(kam, (p as Node3D).global_position):
				if arandi:
					continue
				d["dene"] = int(d.get("dene", 0)) + 1
				if int(d["dene"]) % 4 == 1:      # iki saniyede bir; uzaktaki yerler de yeniden denenir
					d.erase("arandi")
					_is_kam = kam
					_is_kur(p)
					_is_kam = null
					arandi = true
				continue
		if Vector2(p.position.x - d["at"].x, p.position.z - d["at"].z).length() > 0.12:
			_is_kur(p, false)
		elif d["yerde"]:
			# Katılar sonradan kurulur (set arka planda yüklenir, barikat aşama atlar): parçaların yeri dolduysa iş yanına taşınır
			var tokmak: bool = d["alet"] == "mallet"
			if _is_engel(p, p.position, p.basis, KAZIK if tokmak else TOMRUK, 0.3 if tokmak else 0.48, false):
				_is_kur(p)


## Onarım ekibini gösterir / gizler (giriş konuşmasında kameranın önünden geçmesinler; iş başlayınca çıkarlar).
## Dövüş gediğe girince taşıyıcılar yükleriyle depoya geri koşar, orada siner; bitince işlerine dönerler (silahsız adamlar,
## Niko da, kılıçların arasından yük taşıyordu)
var cekil := false

func geri_cek(on: bool) -> void:
	cekil = on
	for c: Dictionary in crew:
		var p: Person = c["node"]
		if not is_instance_valid(p):
			continue
		var t := float(c["t"])
		if on and t > 0.03 and t < 0.5:
			c["t"] = 1.0 - t      # şeritte aynı yer, dönüş yarısı
		elif not on and c.has("cekik"):
			c.erase("cekik")
			c["t"] = 0.0
			p.set_activity("carry")
	_isciler_cek(on)


## Barikatın dibindeki işçiler de silahsız: dövüş gediğe girince tokmağı bırakmadan geriye koşar, iki yanda siner; bitince
## işlerinin başına döner (kılıçların arasında kazık çakmayı sürdürüyor, oyuncuyla rakibin arasını kapatıyorlardı)
var _cek_no := 0

func _isciler_cek(on: bool) -> void:
	_cek_no += 1
	for i in builders.size():
		var p: Person = builders[i] if is_instance_valid(builders[i]) else null
		if p == null or not p.is_inside_tree() or (not on and not p.has_meta("isci_yer")):
			continue
		if on and not p.has_meta("isci_yer"):
			p.set_meta("isci_yer", [p.global_position, p.rotation.y, String(p.get_meta("pre_cover", p.activity))])
			p.remove_meta("pre_cover")      # top siperinde sinmişken çekildi: siper bitince sığınakta tokmak sallamasın
		_isci_git(p, i, on, _cek_no)


func _isci_siginak(i: int, yer: Vector3) -> Vector3:
	var yan := -1.0 if i % 2 == 0 else 1.0
	var s := Vector3(yan * (8.2 + (i / 2) * 1.3), 0.0, yer.z - 4.4 - (i / 2) * 0.5)
	if sur != null:
		s.x += sur.gedik().x
	return Person.clear_spot(get_tree(), s, null)


func _isci_git(p: Person, i: int, on: bool, no: int) -> void:
	var k: Array = p.get_meta("isci_yer")
	p.set_activity("")
	await Stage.approach(p, _isci_siginak(i, k[0]) if on else k[0], 0.0, 3.4 if on else 2.0, Vector3.ZERO,
		func(x: float, z: float) -> float: return _ry(x, z) + global_position.y)
	if not is_instance_valid(p) or no != _cek_no:
		return
	if on:
		if sur != null:
			p.face_toward(sur.gedik() + Vector3(0, 1.0, 0))
		p.set_activity("crouch")
	else:
		p.global_position = k[0]
		p.rotation.y = k[1]
		p.set_activity(k[2])
		p.remove_meta("isci_yer")


## İş bitti: ekip yükünü ve aletini bırakmış, iki yanda durup kapanan gediğe bakar (ekran karanlıkken çağrılır)
var paydos := false

func paydos_yap(gorunen: Array = []) -> void:
	paydos = true
	_cek_no += 1
	var n := 0
	for c: Dictionary in crew:
		var p: Person = c["node"]
		if not is_instance_valid(p):
			continue
		_yuk_hali(p, false)
		p.set_activity("")
		p.visible = n < 3 or p in gorunen
		_paydos_yeri(p, Vector3(-7.4 - n * 1.15, 0.0, 8.6 - (n % 2) * 0.9))
		n += 1
	for i in builders.size():
		var p: Person = builders[i] if is_instance_valid(builders[i]) else null
		if p == null:
			continue
		p.set_activity("")
		_paydos_yeri(p, Vector3((-6.2 if i % 2 == 0 else 7.6) - (0.0 if i % 2 == 0 else -1.2) * (i / 2), 0.0, 7.2 - (i / 2) * 1.1))
		if _is.has(p) and is_instance_valid(_is[p]["n"]):
			(_is[p]["n"] as Node3D).visible = false


func _paydos_yeri(p: Person, yer: Vector3) -> void:
	if sur != null:
		yer.x += sur.gedik().x
	yer = Person.clear_spot(get_tree(), yer, p)
	yer.y = _ry(yer.x, yer.z) + global_position.y
	p.global_position = yer
	if sur != null:
		p.face_toward(sur.gedik() + Vector3(0, 1.0, 0))


func set_crew_active(on: bool) -> void:
	for c: Dictionary in crew:
		var p: Node3D = c["node"]
		if is_instance_valid(p):
			p.visible = on


## Şeritteki yeri (evre 0..1: gidiş, dönüş).
func _crew_pos(c: Dictionary, ph: float) -> Vector3:
	var k := smoothstep(0.0, 0.45, ph) if ph < 0.5 else 1.0 - smoothstep(0.55, 1.0, ph)
	k = minf(k, float(c.get("kmax", 1.0)))      # katı (aşama 4 çiti) şeridi kestiyse önünde teslim eder (katidan_cikar)
	var p := (c["a"] as Vector3).lerp(c["b"], k)
	p.y = _ry(p.x, p.z)
	return p


func _gap(hud: Node, c: Dictionary, ph: float) -> float:
	# Yana çekilmiş (off) yeriyle: şeridin çizgisi açık olsa da kendisi çizgide durabilir
	return _canli_gap(hud, global_transform * (_crew_pos(c, ph) + (c.get("off", Vector3.ZERO) as Vector3)))


## g noktasının konuşmanın görüş çizgisine yatay uzaklığı. Hud'ın çizgisi replik başındaki göz ve baştır; düelloda oyuncu ve
## konuşan replik boyunca yer değiştirir: çizginin bugünkü hâli (kamera → konuşanın başı) de ölçülür, küçüğü alınır.
## (20 =hit: D20_G_DUEL sırasında omzunda yükle geçen taşıyıcı Giustiniani'nin önündeydi, VISAUDIT personhidden.)
func _canli_gap(hud: Node, g: Vector3) -> float:
	if hud == null:
		return INF
	var d: float = hud.sightline_gap(g)
	if (hud.get("sightline") as PackedVector3Array).size() < 2 or not is_instance_valid(_konusan) or not _konusan.is_inside_tree():
		return d
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return d
	var a := Vector2(cam.global_position.x, cam.global_position.z)
	var b := Vector2(_konusan.global_position.x, _konusan.global_position.z)
	var ab := b - a
	if ab.length_squared() < 0.25:
		return d
	var q := Vector2(g.x, g.z)
	var t := (q - a).dot(ab) / ab.length_squared()
	if t <= 0.0 or t >= 0.95:      # göz ucunda pay yok (Hud.sightline_gap)
		return d
	return minf(d, (a + ab * t).distance_to(q))


## Replik başladı (Hud): oyuncuyla konuşanın arasındaki taşıyıcı çizginin dışına geçer (evresini ilerletir),
## ötekiler replik bitene dek çizgiye girmeden bekler (_update_crew).
func dodge(_eye: Vector3, _head: Vector3, _speaker: Node3D) -> void:
	_konusan = _speaker
	var hud := get_tree().get_first_node_in_group("hud")
	if sur != null and not sur.eski_mi:
		_dodge_builders(hud)
	for c: Dictionary in crew:
		var p: Node3D = c["node"]
		if not is_instance_valid(p) or not p.visible or p.get_parent() is Duelist:      # dövüşe kalkan işçi: onu düello yürütür
			continue
		var ph: float = c["t"]
		var n := 0
		var off0: Vector3 = c.get("off", Vector3.ZERO)
		# Çizgiden çıktığı yer başka bir taşıyıcının (ayakta birinin) içi de olmasın (eskiden öbür şeritteki
		# taşıyıcının üstüne konabiliyordu)
		while (_gap(hud, c, ph) < 1.0 or (n > 0 and Unclip.crowded(p, global_transform * (_crew_pos(c, ph) + off0), 0.45))) and n < 100:
			ph = fmod(ph + 0.01, 1.0)
			n += 1
		if n >= 100:
			# Her yer dolu: hiç değilse konuşmanın görüş çizgisinden çıkar
			ph = c["t"]
			n = 0
			while _gap(hud, c, ph) < 1.0 and n < 100:
				ph = fmod(ph + 0.01, 1.0)
				n += 1
		if n > 0:
			c["t"] = ph
			# Yana çekilmiş yeriyle (off): _gap onu ölçtü; eskiden şeridin çizgisine konup görüşün önünde kalıyordu
			var at := _crew_pos(c, ph) + (c.get("off", Vector3.ZERO) as Vector3)
			if Unclip.in_solid(self, global_transform * at):
				# Yeni evresinde eski yana çekilme payı onu bir katının içine koyuyor: şeridine döner
				c["off"] = Vector3.ZERO
				at = _crew_pos(c, ph)
			at.y = _ry(at.x, at.z)
			p.position = at


## Yeni sur setinde (SurSet yeni): görüş çizgisindeki işçi barikat boyunca (x) boş bir yere kayar; z'si aynı kalır (arkası
## barikatın kutusu, önü taşıyıcıların varışı: Unclip.clear_line'ın 1,3 m'lik yana çekilmesi orada yer bulamıyordu, işçi
## komutanla oyuncunun arasında kalıyordu: VISAUDIT personhidden D20_G_ASSAULT / D20_G_REPELLED / D20_G_DONE). Eski sette yok.
func _dodge_builders(hud: Node) -> void:
	if hud == null:
		return
	for b in builders:
		var p: Node3D = b as Node3D if is_instance_valid(b) else null
		if not is_instance_valid(p) or not p.visible or p.get_parent() is Duelist:      # dövüşe kalkan işçi: onu düello yürütür
			continue
		if hud.sightline_gap(p.global_position) >= 1.0:
			continue
		for dx: float in [1.2, -1.2, 1.8, -1.8, 2.4, -2.4, 3.0, -3.0]:
			var at := p.position + Vector3(dx, 0, 0)
			at.y = _ry(at.x, at.z)
			var g := global_transform * at
			if hud.sightline_gap(g) < 1.0 or Unclip.in_solid(self, g, 0.25) or Unclip.crowded(p, g, 0.55):
				continue
			p.position = at
			if _is.has(p):
				_is_kur(p, false)      # iş yeri de onunla (kesme anında)
			break


const EKIP_UZAK := 150.0
const OYUNCU_PAY := 1.7      # taşıyıcı oyuncuya bundan yakın geçmez (m): sırtındaki küfe kameranın önünde toprak tepe gibi duruyordu
var _ekip_dt := 0.0

func _update_crew(delta: float) -> void:
	if crew.is_empty() or paydos:
		return
	# Oyuncu uzaktayken (açık dünya) taşıyıcılar 4 karede bir ilerler
	var kam := get_viewport().get_camera_3d()
	_ekip_dt += delta
	if kam and Engine.get_process_frames() % 4 != 0 and is_instance_valid(crew[0]["node"]) \
			and kam.global_position.distance_to((crew[0]["node"] as Node3D).global_position) > EKIP_UZAK:
		return
	delta = _ekip_dt
	_ekip_dt = 0.0
	var hud := get_tree().get_first_node_in_group("hud")
	var oyuncu := get_tree().get_first_node_in_group("player") as Node3D
	for c: Dictionary in crew:
		var p: Person = c["node"]
		if not is_instance_valid(p) or not p.visible or p.get_parent() is Duelist:      # dövüşe kalkan işçi: onu düello yürütür
			continue
		if p.rig and p.rig.activity == "crouch":
			continue          # top atışında çömelmiş: çömelik kaymaz
		_bos_bekleyen(c, p, delta)
		var t_old: float = c["t"]
		if cekil and (t_old <= 0.03 or t_old >= 0.985):
			c["cekik"] = true
			p.set_activity("crouch")
			continue
		var nt := fmod(float(c["t"]) + delta * float(c["speed"]) * (2.2 if cekil else 1.0), 1.0)
		if _gap(hud, c, c["t"]) < 1.0:
			# Konuşmanın görüş çizgisinde kalmış (replik başlarken görünmüyordu ya da yolu kapalıydı): hızla çizgiden çıkar
			nt = fmod(float(c["t"]) + delta * float(c["speed"]) * 6.0, 1.0)
		elif _gap(hud, c, nt) < 1.0:
			nt = c["t"]      # konuşmanın önünden geçmez: bekler
		c["t"] = nt
		var ph: float = c["t"]
		var a: Vector3 = c["a"]
		var b: Vector3 = c["b"]
		# Biri (yaralı taşıyanlar, komutan, düellocu, ekipten bir başkası) yakından geçerse yana çekilir, sonra şeridine
		# döner. Yana çekildiği yer bir katının (ok sandığı, siper) içiyse oraya girmez.
		var base := _crew_pos(c, ph)
		var off: Vector3 = c.get("off", Vector3.ZERO)
		var gb := global_transform * base
		var push := Unclip.push(p, gb + off, 1.0)
		if oyuncu != null:
			var ov := gb + off - oyuncu.global_position
			if absf(ov.y) < 2.0 and Vector2(ov.x, ov.z).length() < OYUNCU_PAY:
				var ol := maxf(Vector2(ov.x, ov.z).length(), 0.05)
				push += ov / ol * (OYUNCU_PAY - ol) / OYUNCU_PAY * 1.5
		push.y = 0.0
		if push != Vector3.ZERO:
			var want := (off + push * delta * 4.0).limit_length(1.1)
			# ...ve yandaki şeridin taşıyıcısının içine de girmez (22'de depo önünde ikisi iç içe kalıyordu)
			# ...ve konuşmanın görüş çizgisine de itilmez (yana çekilme payı çizgi denetiminden sonra değişiyordu)
			if not Unclip.in_solid(self, global_transform * (base + want)) and not Unclip.crowded(p, global_transform * (base + want), 0.45) \
					and _canli_gap(hud, global_transform * (base + want)) >= minf(1.0, _canli_gap(hud, global_transform * (base + off))):
				off = want
		else:
			off = off.lerp(Vector3.ZERO, clampf(delta * 1.5, 0.0, 1.0))
		c["off"] = off
		base += off
		base.y = _ry(base.x, base.z)
		# Görünen zemin (moloz yamacı, set): hesaplanan yükseklik onunla uyuşmazsa ona basar (gömülmez, havada kalmaz)
		var fy := Unclip.floor_y(self, global_transform * base, 0.9, 0.9)
		if not is_nan(fy):
			base.y = fy - global_position.y
		# Son denetim: yeni yer ayakta birinin (öbür taşıyıcı, düellocu, savunan) içindeyse o kare ilerlemez, bekler
		if p.is_inside_tree() and Unclip.blocks_step(p, p.global_position, global_transform * base, 0.5):
			c["t"] = t_old
			var bek: float = float(c.get("bek", 0.0)) + delta
			if bek > 0.3:
				bek = 0.0
				p.yol_iste(crew.map(func(k: Dictionary): return k["node"]))
			c["bek"] = bek
			continue
		c["bek"] = 0.0
		# ...ve adım gövde hizasında görünen bir katıyı (tamamlanmış barikat aşaması, ok sandığı) kesiyorsa o kare
		# ilerlemez, yana çekilmesi şeride döner. Savaş modunda gedikte koşan dövüşçüler çoğaldı: yana çekilen taşıyıcı
		# bitmiş aşamanın içinden geçiyordu (20, WALKTHRU)
		# Gövde ışını kenarı ıskalasa da omuz katıya girebilir: yana çekilme payı şeritte ilerlerken yeni yerinde denetlenmiyordu,
		# siperin köşesine sürtünen taşıyıcı içine giriyordu (20 VISAUDIT insolid)
		if p.is_inside_tree() and (_crosses_solid(p, p.global_position, global_transform * base) \
				or (Unclip.in_solid(self, global_transform * base) and not Unclip.in_solid(self, p.global_position))):
			c["t"] = t_old
			c["off"] = off * 0.5
			continue
		p.position = base
		if not cekil:
			_yuk_hali(p, ph < 0.5)
		var dir := (b - a) if ph < 0.5 else (a - b)
		p.rotation.y = lerp_angle(p.rotation.y, atan2(dir.x, dir.z), clampf(delta * 6.0, 0.0, 1.0))


## Eli boş dönen taşıyıcı yolu kapalıyken (konuşma sürüyor, biri geçiyor) elini kaşına siper edip gökten ok gözler; okların altında
## kolları iki yanında dimdik duruyordu. Yol açılınca yürüyüşüne döner.
const BOS_BEKLE := 0.5      # bu kadar (sn) ilerleyemeyen
func _bos_bekleyen(c: Dictionary, p: Person, delta: float) -> void:
	var durdu: bool = c["t"] == c.get("t_son", -1.0)
	c["t_son"] = c["t"]
	c["bos_dur"] = float(c.get("bos_dur", 0.0)) + delta if durdu else 0.0
	if p.activity == "goge_siper":
		if not durdu:
			p.set_activity("")
	elif p.activity == "" and float(c["bos_dur"]) > BOS_BEKLE and is_instance_valid(p._carried) and not p._carried.visible:
		p.set_activity("goge_siper")


## Taşıyıcı yükünü gedikte bırakır, depoya boş döner, orada yenisini alır (bütün gece aynı dolu fıçıyı gezdiriyordu).
## Yük gizlenir, silinmez: evre başa dönünce yine elinde (18. bölümün taşıyıcıları gibi).
func _yuk_hali(p: Person, dolu: bool) -> void:
	if not is_instance_valid(p._carried) or p._carried.visible == dolu:
		return
	p._carried.visible = dolu
	if dolu:
		if p.has_meta("omuz_yuk"):
			p.set_meta("shoulder_load", true)
		p.set_activity("carry")
	else:
		if p.has_meta("shoulder_load"):
			p.set_meta("omuz_yuk", true)
			p.remove_meta("shoulder_load")
		p.set_activity("")


## a'dan b'ye gövde hizasında (1 m) görünen bir katı var mı (karakterler sayılmaz)
func _crosses_solid(p: Node3D, a: Vector3, b: Vector3) -> bool:
	if a.distance_to(b) < 0.001:
		return false
	var q := PhysicsRayQueryParameters3D.create(a + Vector3(0, 1.0, 0), b + Vector3(0, 1.0, 0), 1)
	var space := p.get_world_3d().direct_space_state
	for i in 4:
		var h := space.intersect_ray(q)
		if h.is_empty():
			return false
		var col = h["collider"]
		if col is StaticBody3D and Unclip.visible_body(col):
			return true
		if col is CollisionObject3D:
			q.exclude = q.exclude + [(col as CollisionObject3D).get_rid()]
	return false


func _process(delta: float) -> void:
	_t += delta
	_update_burning(delta)
	if not _dip.is_empty():
		_dip_yurut(delta)
	_update_crew(delta)
	if not _is.is_empty():
		_is_izle(delta)
	for d: Dictionary in cauldrons:
		var l: OmniLight3D = d["light"]
		var fz := float((d["pos"] as Vector3).x) * 1.7      # her ateş kendi fazında (ışığın yerel konumu hep aynı)
		l.light_energy = 1.475 + sin(_t * 9.0 + fz) * 0.25 + sin(_t * 23.0 + fz * 2.3) * 0.075


## Önizleme / test: bütün kazanlar birlikte döker.
func demo_pour() -> void:
	for d: Dictionary in cauldrons:
		pour(d, Vector3((d["pos"] as Vector3).x, 0.0, 18.0), 3)
