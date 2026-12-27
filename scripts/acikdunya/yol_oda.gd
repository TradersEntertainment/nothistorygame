extends Node
## AÇIK DÜNYA · ÇADIRIN İÇİ: örtünün altında uyunan yer. Oyuncu yatağa uzanır, kapının bezi iner; her gün için bir gece, bir gündüz
## geçer, direğe bir çentik atılır. Kendi küçük dünyasında (SubViewport) çizilir: sahne değişirken ve sıradaki bölüm kurulurken de
## görünür, kurulumun nabzında (LoadingScreen.nabiz) ilerler. Işık yol_oda.gdshader'da hesaplanır, ışık düğümü yoktur.
##   const ODA := preload("res://scripts/acikdunya/yol_oda.gd")
##   var o := ODA.new(); ust.add_child(o)
##   o.kur({"bas": [gün no, saat], "son": [gün no, saat], "yon": kapının baktığı yaw, "kuzey": Basis})
##   doku() örtünün altına konacak görüntü · basla() · adim(dt) her kare ve her nabız · degissin() yattı, kapı indi: sahne değişebilir
##   sabah() sıradaki bölüm hazır · bitti() kalktı · birak()
## Gün uzunluğu: hepsi (iniş, günler, kalkış) 5,5 sn'yi geçmez; bölüm hazır değilse son gece uzar.

const SahneAc := preload("res://scripts/level/sahne_ac.gd")
const SH := preload("res://scripts/acikdunya/yol_oda.gdshader")
const Takvim := preload("res://scripts/acikdunya/gok_takvimi.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const CADIR := "res://assets/models/g/mekan2/asker_cadiri2.glb"
const ESYA := "res://assets/models/g/esya/%s.glb"
const YER := "res://assets/textures/zemin_el/zemin_renk.jpg"
const GURULTU := "res://assets/textures/zemin_gurultu.png"
const BUYU := 1.25                 # dışarıdan 4 m'lik çadır: içi biraz ferah
const YATIS := 1.35                # sn: uzanma, kapının inmesi
const KALKIS := 0.85
const GOZ0 := Vector3(-0.30, 1.12, 0.98)      # yatağa oturmuş
const GOZ1 := Vector3(-0.38, 0.70, 0.74)      # uzanmış, başı heybeye dayalı
const BAK0 := Vector3(0.02, 0.86, -1.6)
const BAK1 := Vector3(0.10, 0.655, -1.0)
const FENER := Vector3(-1.15, 0.62, -0.85)

var sv: SubViewport
var kam: Camera3D
var saat_gecti := 0.0              # baştan beri geçen oyun saati
var _m: Array[ShaderMaterial] = []
var _t := 0.0
var _faz := 0.0                    # sn: yatıştan beri
var _kalk := -1.0
var _bas := [0, 12.0]
var _uzun := 24.0                  # toplam oyun saati
var _tut := 24.0                   # sıradaki bölüm hazır değilse burada beklenir (son gecenin karanlığı)
var _hiz := 12.0                   # oyun saati / sn
var _safak: Array[float] = []      # çentiklerin atıldığı an (oyun saati)
var _centik := 0.0
var _don := Basis.IDENTITY         # sahne yönü → odanın yönü
var _kuzey := Basis.IDENTITY
var _sabah := false
var _basladi := false
var _golge := 0.0
var _gol_t := 0.0
var _ses_n := 0


func kur(o: Dictionary) -> void:
	name = "YolOda"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bas = o.get("bas", [Takvim.gun(24, 4), 20.0])
	var son: Array = o.get("son", [int(_bas[0]) + 1, 8.0])
	_uzun = maxf((int(son[0]) - int(_bas[0])) * 24.0 + float(son[1]) - float(_bas[1]), 0.5)
	_kuzey = o.get("kuzey", Basis.IDENTITY)
	_don = Basis(Vector3.UP, -float(o.get("yon", 0.0)))
	for d in range(1, int(son[0]) - int(_bas[0]) + 1):
		var s := d * 24.0 - float(_bas[1]) + float(Takvim.dogus_batis(int(_bas[0]) + d)[0])
		_safak.append(minf(s, _uzun - 0.05))
	# Son karanlık: gece açılan bölümde açılış anı, gündüz açılanda son gecenin ortası
	_tut = _uzun
	var z := _uzun
	while z > 0.0 and _yuk(z) > -9.0:
		z -= 0.25
	if z > 0.0:
		_tut = _uzun if _yuk(_uzun) < -4.0 else maxf(z - 1.0, 0.0)
	var n := maxf(_safak.size(), 0.6)
	_hiz = _uzun / clampf(1.35 * n + 0.5, 1.1, 3.3)
	_dunya()
	_yaz(0.0)


func _yuk(z: float) -> float:
	var h := float(_bas[1]) + z
	return Takvim.gunes_y(int(_bas[0]) + floori(h / 24.0), fposmod(h, 24.0))


func doku() -> Texture2D:
	return sv.get_texture()


func basla() -> void:
	_basladi = true
	sv.size = _boy()
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func degissin() -> bool:
	return _faz >= YATIS


func sabah() -> void:
	_sabah = true


func bitti() -> bool:
	return _kalk >= KALKIS


func birak() -> void:
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	queue_free()


func _boy() -> Vector2i:
	var b := get_tree().root.size
	var k := minf(1.0, 1080.0 / maxf(b.y, 1.0))
	return Vector2i(maxi(int(b.x * k), 320), maxi(int(b.y * k), 180))


# ------------------------------------------------------------------ akış

func adim(dt: float) -> void:
	if not _basladi:
		return
	var d := minf(dt, 0.2)
	_t += minf(dt, 0.12)
	_faz += minf(dt, 0.1)
	if _faz > YATIS * 0.8:
		var son := _uzun if _sabah else _tut
		# Durağa yumuşak varış; alaca ağır, gece yarısı ve öğle hızlı akar
		var y := _yuk(saat_gecti)
		var v := _hiz * (0.72 if absf(y) < 12.0 else 1.25) * clampf((son - saat_gecti) / (_hiz * 0.25) + 0.12, 0.0, 1.0)
		v *= smoothstep(YATIS * 0.8, YATIS * 0.8 + 0.4, _faz)
		saat_gecti = minf(saat_gecti + v * d, son)
	var hedef := 0.0
	for s in _safak:
		if saat_gecti >= s - 0.01:
			hedef += 1.0
	if _centik < hedef:
		if int(_centik) >= _ses_n:
			_ses_n = int(_centik) + 1
			Audio.sfx("yont", -18.0, 1.26)
			Audio.sfx("gicir_ince", -16.0, 1.18)
		_centik = minf(minf(floorf(_centik) + 1.0, hedef), _centik + d * 5.0)
	if _sabah and _kalk < 0.0 and saat_gecti >= _uzun - 0.02 and _centik >= _safak.size() and _faz > YATIS:
		_kalk = 0.0
		Audio.sfx("cloth", -15.0, 0.9)
	if _kalk >= 0.0:
		_kalk += minf(dt, 0.1)
	_yaz(dt)


func _yaz(dt: float) -> void:
	var h := float(_bas[1]) + saat_gecti
	var j := int(_bas[0]) + floori(h / 24.0)
	var g := Takvim.gok(j, fposmod(h, 24.0))
	var y: float = g["gunes_y"]
	var gun := smoothstep(-7.0, 9.0, y)
	var gy: Vector3 = _don * (_kuzey * (g["gunes"] as Vector3))
	var ay: Vector3 = _don * (_kuzey * (g["ay"] as Vector3))
	var renk := Color("ff8a48").lerp(Color("fff0d8"), smoothstep(1.0, 24.0, y))
	var gg := Vector3(renk.r, renk.g, renk.b) * 3.1 * smoothstep(-1.2, 7.0, y)
	var yon := gy
	if y < -1.2:
		yon = ay
		gg = Vector3(0.42, 0.55, 0.95) * 0.16 * smoothstep(0.0, 10.0, g["ay_y"]) * lerpf(0.25, 1.0, g["evre"])
	if yon.y < 0.03:
		yon.y = 0.03
	var gok := Vector3(0.080, 0.112, 0.190).lerp(Vector3(0.72, 0.83, 1.02), gun)
	gok += Vector3(0.34, 0.13, 0.06) * exp(-pow((y + 1.0) / 6.0, 2.0)) * 0.6      # tan ve gurub kızıllığı
	# Dışarıdaki gece ateşi bezde titrer
	var tit := 0.82 + 0.10 * sin(_t * 7.3) + 0.08 * sin(_t * 11.9 + 1.7) + 0.06 * sin(_t * 17.1 + 0.4)
	var ates := Vector3(1.0, 0.50, 0.19) * 0.42 * tit * (1.0 - smoothstep(-7.0, 1.0, y))
	var poz := lerpf(3.1, 1.12, smoothstep(-9.0, 6.0, y))
	# Nöbetçi: gece, ateşle çadırın arasından geçer
	if y < -7.0 and _faz > YATIS:
		_gol_t += minf(dt, 0.12)
	var u := fposmod(_gol_t, 6.5) / 3.6
	_golge = smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.9, 1.0, u)) * (1.0 - smoothstep(-11.0, -6.0, y))
	var kal := smoothstep(0.0, 1.0, clampf(_kalk / KALKIS, 0.0, 1.0)) if _kalk >= 0.0 else 0.0
	var kap := smoothstep(0.10, 1.0, clampf(_faz / (YATIS * 0.92), 0.0, 1.0))
	var kv := _faz / (YATIS * 0.92)
	kap = minf(kap, 1.0) if kv >= 1.0 else kap
	kap *= 1.0 - 0.45 * kal
	for m in _m:
		m.set_shader_parameter("g_yon", yon.normalized())
		m.set_shader_parameter("g_renk", gg)
		m.set_shader_parameter("gok", gok)
		m.set_shader_parameter("ates", ates)
		m.set_shader_parameter("poz", poz)
		m.set_shader_parameter("t", _t)
		m.set_shader_parameter("kap", kap)
		m.set_shader_parameter("golge", _golge)
		m.set_shader_parameter("golge_a", lerpf(-1.35, -0.42, clampf(u, 0.0, 1.0)))
		m.set_shader_parameter("centik", _centik)
	var ufuk := gok * 1.25 + gg * 0.10
	var e := kam.environment
	e.background_color = Color(ufuk.x * poz, ufuk.y * poz, ufuk.z * poz).clamp(Color.BLACK, Color(0.96, 0.96, 0.96)).linear_to_srgb()
	# Göz: oturur, uzanır, sonra doğrulup kapıya yönelir. Beklerken yalnız soluk alır
	var yat := smoothstep(0.0, 1.0, clampf(_faz / YATIS, 0.0, 1.0)) * (1.0 - kal)
	var goz := GOZ0.lerp(GOZ1, yat) + Vector3(0.10, 0.10, -0.30) * kal
	goz.y += 0.004 * sin(_t * 1.5) * yat
	var bak := BAK0.lerp(BAK1, yat)
	kam.fov = lerpf(66.0, 55.0, yat)
	kam.transform = Transform3D(Basis.looking_at(bak - goz, Vector3(0.05 * yat, 1.0, 0.0)), goz)
	if kam.is_inside_tree():
		kam.force_update_transform()


# ------------------------------------------------------------------ dünya

func _dunya() -> void:
	sv = SubViewport.new()
	sv.name = "Oda"
	sv.own_world_3d = true
	sv.transparent_bg = false
	sv.handle_input_locally = false
	sv.gui_disable_input = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sv.size = Vector2i(320, 180)
	add_child(sv)
	kam = Camera3D.new()
	kam.near = 0.03
	kam.far = 80.0
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	kam.environment = e
	sv.add_child(kam)
	kam.current = true
	var kok := Node3D.new()
	sv.add_child(kok)
	# Yer: içeride ve kapının önünde
	var yer := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(44.0, 44.0)
	yer.mesh = pl
	var ym := _malz(4, null, Vector3(0.92, 0.88, 0.80))
	ym.set_shader_parameter("yerler", load(YER))
	yer.material_override = ym
	kok.add_child(yer)
	# Çadır: ordugâhtaki asker çadırının kendisi (kapısı modelde +X; odada −Z)
	var c := _model(kok, CADIR, 1, Vector3(1.10, 1.04, 0.94))
	if c:
		c.transform = Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3.ONE * (4.0 / 0.998) * BUYU), Vector3(0, 1.366 * BUYU - 0.09, 0))      # eteği yere değsin
	for k: Array in [[Vector3(1.6, 0, -9.0), 0.8], [Vector3(-3.6, 0, -12.5), -0.9], [Vector3(5.4, 0, -15.0), 2.2]]:
		var u := _model(kok, CADIR, 6, Vector3(1.0, 0.95, 0.86))
		if u:
			u.transform = Transform3D(Basis(Vector3.UP, float(k[1])) * Basis.from_scale(Vector3.ONE * 4.0), (k[0] as Vector3) + Vector3(0, 1.36, 0))
	# Kapının bezi
	var ka := MeshInstance3D.new()
	ka.mesh = _izgara(44, 26)
	ka.custom_aabb = AABB(Vector3(-0.8, 0, -2.2), Vector3(1.8, 1.8, 1.2))
	ka.material_override = _malz(2, null, Vector3(0.64, 0.56, 0.43))
	kok.add_child(ka)
	# Yontma direk, çentikleri yatana dönük
	var dk := Mutfak.direkler(kok, [[Vector3(0, -0.05, 0), Vector3(0.012, 3.2, 0), 0.056]], Color("8a6844"), 5)
	var dm := _malz(3, Mutfak.damar_mat().albedo_texture, Vector3(1.0, 0.94, 0.86))
	dm.set_shader_parameter("direk_yon", Vector2(GOZ1.x, GOZ1.z))
	dk.material_override = dm
	# Bıçak son çentiğin üstünde direğe saplı durur
	var yy := Vector3(GOZ1.x, 0, GOZ1.z).normalized()
	var b := _model(kok, ESYA % "esya_bicak", 0, Vector3(1.25, 1.2, 1.15))
	if b:
		var uc := Vector3(-0.10, -0.26, 0.50)      # modelde bıçağın ucu ve sapının sonu
		var sap := (Vector3(0.02, 0.21, -0.50) - uc).normalized()
		var eg := Basis(Quaternion(sap, (yy.rotated(Vector3.UP, 0.55) + Vector3(0, -0.22, 0)).normalized())) * Basis.from_scale(Vector3.ONE * 0.22)
		b.transform = Transform3D(eg, Vector3(0, 0.895, 0) + yy * 0.022 - eg * uc)
	_yatak(kok)
	var ts := _esya(kok, "el/esya_testi", 0.34)
	if ts:
		ts.position += Vector3(0.52, 0, -0.55)
	var ks := _esya(kok, "el/esya_corba_kasesi", 0.075)
	if ks:
		ks.position += Vector3(0.30, 0, -0.36)
	var ht := _esya(kok, "esya_barut_torbasi", 0.30)      # azık torbası, bezin dibinde
	if ht:
		ht.position += Vector3(0.98, 0, -0.62)
	var kf := _esya(kok, "esya_katli_kaftan", 0.16)
	if kf:
		kf.position += Vector3(0.86, 0, 0.02)


func _malz(tur: int, d: Texture2D, ton := Vector3.ONE) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SH
	m.set_shader_parameter("tur", tur)
	m.set_shader_parameter("ton", ton)
	m.set_shader_parameter("gurultu", load(GURULTU))
	m.set_shader_parameter("ates_yer", FENER)
	if d:
		m.set_shader_parameter("doku", d)
	_m.append(m)
	return m


## Hazır model, malzemesi odanın ışığıyla
func _model(ust: Node3D, yol: String, tur: int, ton := Vector3.ONE) -> Node3D:
	if not ResourceLoader.exists(yol):
		return null
	var n := SahneAc.ornek(yol)
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var o := mi.get_active_material(0) as BaseMaterial3D
		mi.material_override = _malz(tur, o.albedo_texture if o else null, ton)
	ust.add_child(n)
	return n


## Eşya: tabanı yerde, boyu (dik) ya da en uzun kenarı ölçülü
func _esya(ust: Node3D, ad: String, boy: float) -> Node3D:
	var k := _model(ust, ESYA % ad, 0)
	if k == null:
		return null
	var ilk := true
	var kutu := AABB()
	for mi: MeshInstance3D in k.find_children("*", "MeshInstance3D", true, false):
		var x := Transform3D.IDENTITY
		var p: Node = mi
		while p != k:
			x = (p as Node3D).transform * x
			p = p.get_parent()
		var q := x * mi.get_aabb()
		kutu = q if ilk else kutu.merge(q)
		ilk = false
	var s := boy / maxf(kutu.size.y if ad.begins_with("el/") or ad != "esya_bicak" else kutu.get_longest_axis_size(), 0.001)
	var tut := Node3D.new()
	ust.remove_child(k)
	tut.add_child(k)
	ust.add_child(tut)
	k.transform = Transform3D(Basis.from_scale(Vector3.ONE * s), -Vector3(kutu.get_center().x, kutu.position.y, kutu.get_center().z) * s)
	return tut


static func _izgara(nx: int, ny: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in ny + 1:
		for i in nx + 1:
			st.set_uv(Vector2(float(i) / nx, float(j) / ny))
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(float(i) / nx, float(j) / ny, 0))
	for j in ny:
		for i in nx:
			var q := j * (nx + 1) + i
			for k: int in [q, q + 1, q + nx + 1, q + 1, q + nx + 2, q + nx + 1]:
				st.add_index(k)
	return st.commit()


## Yer yatağı: hazır kilim yatak; üstünde bacakların, ayakların kabarttığı yün yorgan
func _yatak(kok: Node3D) -> void:
	# Dokuma kilim, baş ucunda dürülmüş battaniye ("ordugah_kilim_yatak" modeli kilim değil, kırmızı topaklar ve sehpa parçaları)
	load("res://scripts/level/yatak.gd").kur(kok, Vector3(-0.42, 0.01, 0.05), 180.0, Vector2(1.12, 1.92))
	var g := FastNoiseLite.new()
	g.seed = 12
	g.frequency = 2.6
	var nx := 56
	var nz := 84
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nz + 1:
		for i in nx + 1:
			var u := float(i) / nx
			var v := float(j) / nz
			var x := (u - 0.5) * 0.98
			var z := lerpf(0.66, -0.86, v)
			st.set_uv(Vector2(u, v))
			st.set_smooth_group(0)
			st.add_vertex(Vector3(-0.42 + x + 0.012 * sin(z * 9.0), _yorgan(x, v, g), z))
	for j in nz:
		for i in nx:
			var q := j * (nx + 1) + i
			for k: int in [q, q + nx + 1, q + 1, q + 1, q + nx + 1, q + nx + 2]:
				st.add_index(k)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _malz(5, null, Vector3(1.0, 1.0, 1.0))
	kok.add_child(mi)


## Yorganın yüksekliği: x enine (m), v başucundan (0) ayak ucuna (1)
static func _yorgan(x: float, v: float, g: FastNoiseLite) -> float:
	var ac := 0.085 + 0.030 * v      # bacakların aralığı
	var diz := exp(-pow((v - 0.46) / 0.20, 2.0)) * 0.040
	var b := 0.0
	for s: float in [-1.0, 1.0]:
		var w := lerpf(0.130, 0.112, v)
		var h := (lerpf(0.185, 0.120, v) + diz * (1.0 if s > 0.0 else 0.35)) * exp(-pow((x - s * ac) / w, 2.0))
		# Ayaklar: uçları yukarıda, bez aralarında gerilir
		h += 0.115 * exp(-pow((x - s * (ac + 0.020)) / 0.095, 2.0)) * exp(-pow((v - 0.895) / 0.060, 2.0))
		b = log(exp(b * 26.0) + exp(h * 26.0)) / 26.0      # yumuşak birleşim
	b -= log(3.0) / 26.0
	b = maxf(b, 0.0)
	b = maxf(b, 0.170 * exp(-pow(x / 0.21, 2.0)) * (1.0 - smoothstep(0.10, 0.50, v)))      # gövde
	var kir := g.get_noise_2d(x * 1.2, v * 1.9) * 0.030 + absf(g.get_noise_2d(x * 2.4 + 7.0, v * 2.6)) * 0.030
	var kenar := smoothstep(0.49, 0.34, absf(x)) * smoothstep(1.0, 0.95, v)
	return 0.105 * lerpf(0.25, 1.0, kenar) + b * kenar + kir * (0.35 + 0.65 * kenar) + 0.004
