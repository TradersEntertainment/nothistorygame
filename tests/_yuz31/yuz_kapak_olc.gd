extends Node3D
## G31c (madde 1, DÜZELTME 8): göz kapağı ölçütleri ÇİZİLMİŞ karede (motor içi, oyun içi 1600×900, yüz ekranın yarısı;
## malzeme g_deri.gd _malzeme ile aynı: toon, kenar ışığı, köşe rengi, gündüz kontur gölgelendiricisi, gece dolgusu UV2'den).
## Model başına önden (0°) ve 3/4 (0,8 rad), gündüz ve gece: açık ve kapalı (goz_kirp) kare çizilir; kapak pikselleri = iki
## karenin farkı (göz kutusunda). Başvuru: elmacık (göz ortası − 0,42 ipd) ve kapak üstü ten (tools/yuz/olcu.json
## kapak_bilgi.ref_ust_dy; aracın seçtiği, kapağa en yakın ten — boyalı kırışık gölgesi değil). Ölçütler (önden):
##   dE_ust, dE_yan ≤ 6 (CIE76, sRGB→Lab), |dL| ≤ 8; kenar kontrastı (üst ve yan kenar: kapak içi 3 px halka ↔ dışı 3 px
##   halka, L) ≤ %10; kirpik çizgisi (kapak alt kenarında koyu piksel kalınlığı, orta sütun) ≤ 2 px.
## Satır: KAPAKOLC model=<ad> yan=<R|L> aci=<0|46> gece=<0|1> dE_ust= dE_yan= dL_ust= dL_yan= kenar= kirpik= piksel= [HATA=...]
## Son satır: KAPAKTEST PASS|FAIL hata=N model=M (önden gündüz ölçütleri; gece ve 3/4 bilgi + kare)
## Kullanım: xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 res://tests/_yuz31/yuz_kapak_olc.tscn --
##   [--model=a,b] [--cikti=/mutlak/kare/klasoru] [--sayfa=ad]

const Yuz := preload("res://scripts/npc/g_deri_yuz.gd")
const KONTUR := preload("res://assets/shaders/g_deri_kontur.gdshader")
const KADRO := "res://assets/models/g/kadro/"
const BOY := Vector2i(1600, 900)

class SahteG:
	var skel: Skeleton3D
	var kisi: Node3D
	var rig = null
	var ad := ""

var kam: Camera3D
var env: Environment
var isik: DirectionalLight3D
var olcu := {}
var hata := 0
var cikti := ""
var sayfa_ad := ""
var kareler: Array = []


func _ready() -> void:
	var adlar: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--model="):
			adlar = Array(a.substr(8).split(","))
		elif a.begins_with("--cikti="):
			cikti = a.substr(8)
		elif a.begins_with("--sayfa="):
			sayfa_ad = a.substr(8)
	olcu = JSON.parse_string(FileAccess.get_file_as_string("res://tools/yuz/olcu.json"))
	if adlar.is_empty():
		for k in Yuz.Veri.M:
			if float((Yuz.Veri.M[k]["kapak"] as Array)[0]) > 0.0:
				adlar.append(k)
		adlar.sort()
	if cikti != "":
		DirAccess.make_dir_recursive_absolute(cikti)
	get_viewport().size = BOY
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.82)
	we.environment = env
	add_child(we)
	isik = DirectionalLight3D.new()
	isik.rotation = Vector3(-0.6, 0.4, 0.0)
	add_child(isik)
	kam = Camera3D.new()
	kam.fov = 30.0
	add_child(kam)
	kam.current = true
	var n := 0
	for ad in adlar:
		if Yuz.Veri.M.has(str(ad)) and float((Yuz.Veri.M[str(ad)]["kapak"] as Array)[0]) > 0.0:
			await _model(str(ad))
			n += 1
		else:
			print("KAPAKOLC model=%s kirpma=yok" % ad)
	if cikti != "" and sayfa_ad != "" and not kareler.is_empty():
		# sayfa: model başına satır [önden kapalı | 3/4 kapalı | önden gece kapalı] (göz bölgesi kırpılmış, tam çözünürlük)
		var w: int = (kareler[0][0] as Image).get_width()
		var h: int = (kareler[0][0] as Image).get_height()
		var k := 0
		var no := 0
		while k < kareler.size():
			var parca := kareler.slice(k, k + 10)
			var mt := Image.create(w * 3, h * parca.size(), false, Image.FORMAT_RGB8)
			for i in parca.size():
				for j in 3:
					mt.blit_rect(parca[i][j], Rect2i(0, 0, w, h), Vector2i(w * j, h * i))
			mt.save_jpg(cikti.path_join("%s_%02d.jpg" % [sayfa_ad, no]), 0.9)
			k += 10
			no += 1
	print("KAPAKTEST %s hata=%d model=%d" % ["PASS" if hata == 0 else "FAIL", hata, n])
	get_tree().quit()


func _gece_ayar(gece: bool) -> void:
	env.background_color = Color(0.32, 0.36, 0.42) if not gece else Color(0.04, 0.05, 0.09)
	env.ambient_light_energy = 0.95 if not gece else 0.15
	isik.light_energy = 1.0 if not gece else 0.12


## g_deri.gd _malzeme ile aynı ayarlar (gece: emisyon UV2'den; gündüz: kontur gölgelendiricisi)
func _malzeme(m: Node3D, gece: bool, olc: float) -> void:
	for nd in m.find_children("*", "MeshInstance3D", true, false):
		var mi := nd as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as BaseMaterial3D
			var mm := src.duplicate() as BaseMaterial3D
			mm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			mm.specular_mode = BaseMaterial3D.SPECULAR_TOON
			mm.roughness = 0.9
			mm.metallic = 0.0
			mm.cull_mode = BaseMaterial3D.CULL_DISABLED
			mm.disable_receive_shadows = true
			mm.rim_enabled = true
			mm.rim = 0.22
			mm.rim_tint = 0.5
			mm.vertex_color_use_as_albedo = mi.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR != 0
			if gece and mm.albedo_texture != null:
				mm.emission_enabled = true
				mm.emission = Color.WHITE
				mm.emission_texture = mm.albedo_texture
				mm.emission_energy_multiplier = 0.32
				mm.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
				if mi.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_TEX_UV2:
					mm.emission_on_uv2 = true
			if not gece:
				var o := ShaderMaterial.new()
				o.shader = KONTUR
				o.set_shader_parameter("renk", Props.OUTLINE_COLOR)
				o.set_shader_parameter("buyume", Props.OUTLINE_WIDTH / maxf(olc, 0.01))
				mm.next_pass = o
			mi.set_surface_override_material(i, mm)


func _kare() -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	return im


func _model(ad: String) -> void:
	var ps := load(KADRO + ad + ".glb") as PackedScene
	var m := ps.instantiate() as Node3D
	add_child(m)
	m.scale = Vector3.ONE * 1.8      # oyundaki boy (GDeri olcek ≈ 1,8): kontur kalınlığı OUTLINE_WIDTH / ölçek oyundaki gibi
	# oyundaki boy: kadro modeli ≈ 1,75 m (ölçek yalnız kontur kalınlığı için; çerçeve ipd'ye göre)
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var ap := m.find_children("*", "AnimationPlayer", true, false)
	if not ap.is_empty():
		(ap[0] as AnimationPlayer).stop()
	var g := SahteG.new()
	g.skel = sk
	g.kisi = m
	g.ad = ad
	var y = Yuz.new()
	if not y.kur(g):
		print("KAPAKOLC model=%s HATA kur" % ad)
		hata += 1
		m.queue_free()
		return
	var kb: Array = (olcu.get(ad, {}) as Dictionary).get("kapak_bilgi", [])
	var ipd_m: float = float((olcu[ad] as Dictionary)["ipd"])
	var gx := sk.global_transform
	var olc := gx.basis.get_scale().y
	var ipd := ipd_m * olc
	var gozler: Array = []
	for yan in 2:
		var b: Dictionary = kb[yan] if yan < kb.size() else {}
		if not b.has("goz"):
			gozler.append(null)
			continue
		var gp: Array = b["goz"]
		gozler.append(gx * Vector3(gp[0], gp[1], gp[2]))
	if gozler[0] == null or gozler[1] == null:
		print("KAPAKOLC model=%s HATA olcu.json kapak_bilgi.goz yok" % ad)
		hata += 1
		m.queue_free()
		return
	var orta: Vector3 = (gozler[0] + gozler[1]) * 0.5
	var ileri := Vector3(1, 0, 0)     # model ön yönü +X (araç çerçevesi)
	ileri = (gx.basis * ileri).normalized()
	# yüz (≈ 2,3 ipd + saç) ekranın yarısı: fov 30° → uzaklık
	var uzak := (ipd * 4.6) / (2.0 * tan(deg_to_rad(15.0)))
	var satir: Array = []
	for gece in [false, true]:
		_gece_ayar(gece)
		_malzeme(m, gece, olc)
		for aci in [0.0, 0.8]:
			if gece and aci > 0.0:
				continue
			var hedef := orta + Vector3(0, -0.5 * ipd, 0)
			kam.global_position = hedef + ileri.rotated(Vector3.UP, aci) * uzak
			kam.look_at(hedef, Vector3.UP)
			for k in Yuz.IFADE:
				y.w[k] = 0.0
			y._uygula()
			var acik_im: Image = await _kare()
			y.w["goz_kirp"] = 1.0
			y._uygula()
			var kap_im: Image = await _kare()
			for yan in 2:
				var b: Dictionary = kb[yan]
				var r := _olc(acik_im, kap_im, gozler[yan], b, ipd, gx)
				var on: bool = aci == 0.0 and not gece
				var sorun := []
				if on:
					if r["piksel"] < 30:
						sorun.append("piksel")
					if r["dE_ust"] > 6.0 or absf(r["dL_ust"]) > 8.0:
						sorun.append("ust")
					if r["dE_yan"] > 6.0 or absf(r["dL_yan"]) > 8.0:
						sorun.append("yan")
					if r["kenar"] > 0.10:
						sorun.append("kenar")
					if r["kirpik"] > 2:
						sorun.append("kirpik")
				print("KAPAKOLC model=%s yan=%s aci=%d gece=%d dE_ust=%.1f dE_yan=%.1f dL_ust=%.1f dL_yan=%.1f kenar=%.3f kirpik=%d piksel=%d%s" % [
					ad, "R" if yan == 0 else "L", roundi(rad_to_deg(aci)), int(gece), r["dE_ust"], r["dE_yan"], r["dL_ust"], r["dL_yan"],
					r["kenar"], r["kirpik"], r["piksel"], "" if sorun.is_empty() else " HATA=" + ",".join(sorun)])
				if not sorun.is_empty():
					hata += 1
			if cikti != "":
				# göz bölgesi kırpması (iki göz, kaş–burun ucu): tam çözünürlük
				var c := _ekran(orta)
				var gw := absf(_ekran(gozler[0]).x - _ekran(gozler[1]).x)
				var rw := int(clampf(gw * 2.6, 200, 900))
				var rh := int(rw * 0.5)
				var rc := Rect2i(int(c.x) - rw / 2, int(c.y) - rh / 2 - rh / 8, rw, rh).intersection(Rect2i(Vector2i.ZERO, BOY))
				var parca := kap_im.get_region(rc)
				parca.resize(480, 240, Image.INTERPOLATE_LANCZOS)
				satir.append(parca)
	if cikti != "" and satir.size() == 3:
		kareler.append([satir[0], satir[1], satir[2]])
	m.queue_free()
	await get_tree().process_frame


func _lab(c: Color) -> Vector3:
	var l := []
	for v in [c.r, c.g, c.b]:
		l.append(v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4))
	var x: float = (0.4124 * l[0] + 0.3576 * l[1] + 0.1805 * l[2]) / 0.95047
	var yy: float = 0.2126 * l[0] + 0.7152 * l[1] + 0.0722 * l[2]
	var z: float = (0.0193 * l[0] + 0.1192 * l[1] + 0.9505 * l[2]) / 1.08883
	var f := func(t: float) -> float: return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0
	var fx: float = f.call(x)
	var fy: float = f.call(yy)
	var fz: float = f.call(z)
	return Vector3(116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


func _ort(im: Image, p: Vector2, r: int) -> Color:
	var t := Color(0, 0, 0, 0)
	var n := 0
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var x := int(p.x) + dx
			var yy := int(p.y) + dy
			if x >= 0 and yy >= 0 and x < im.get_width() and yy < im.get_height():
				t += im.get_pixel(x, yy)
				n += 1
	return t / maxf(n, 1)


func _olc(acik: Image, kap: Image, goz: Vector3, b: Dictionary, ipd: float, gx: Transform3D) -> Dictionary:
	var c := _ekran(goz)
	var bir := absf(_ekran(goz + kam.global_basis.x * ipd).x - c.x)     # 1 ipd piksel
	var x0 := int(c.x - 0.38 * bir)
	var x1 := int(c.x + 0.38 * bir)
	var y0 := int(c.y - 0.3 * bir)
	var y1 := int(c.y + 0.3 * bir)
	var maske := {}
	var top := Vector3.ZERO
	var Ls: Array = []
	for yy in range(y0, y1):
		for x in range(x0, x1):
			if x < 0 or yy < 0 or x >= BOY.x or yy >= BOY.y:
				continue
			var a := acik.get_pixel(x, yy)
			var k := kap.get_pixel(x, yy)
			if absf(a.r - k.r) + absf(a.g - k.g) + absf(a.b - k.b) > 0.06:
				maske[Vector2i(x, yy)] = true
				Ls.append(_lab(k).x)
	var r := {"dE_ust": 99.0, "dE_yan": 99.0, "dL_ust": 99.0, "dL_yan": 99.0, "kenar": 9.0, "kirpik": 99, "piksel": maske.size()}
	if maske.size() < 10:
		return r
	Ls.sort()
	var Lmed: float = Ls[Ls.size() / 2]
	# kapak ortalaması (kirpik çizgisi hariç: ortancadan 20 L koyu pikseller)
	var n := 0
	var lt := Vector3.ZERO
	var cy := 0.0
	for p: Vector2i in maske:
		var l := _lab(kap.get_pixel(p.x, p.y))
		cy += p.y
		if l.x >= Lmed - 20.0:
			lt += l
			n += 1
	lt /= maxf(n, 1)
	cy /= maske.size()
	# başvurular (kapalı karede)
	var dz := 0.025 * ipd * (1.0 if (gx.affine_inverse() * goz).z > 0.0 else -1.0)
	var yan_p := _ekran(goz + gx.basis.y.normalized() * (-0.42 * ipd) + gx.basis.z.normalized() * dz)
	var lyan := _lab(_ort(kap, yan_p, 4))
	var lust := lyan
	if b.get("ref_ust_dy") != null:
		var ust_p := _ekran(goz + gx.basis.y.normalized() * (float(b["ref_ust_dy"]) * ipd))
		lust = _lab(_ort(kap, ust_p, 4))
	if OS.has_environment("KAPAK_AYRINTI"):
		print("KAPAKDBG lid=%s ust=%s yan=%s yan_p=%s goz_p=%s" % [lt, lust, lyan, yan_p, c])
		for q in [yan_p, c]:
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					kap.set_pixel(clampi(int(q.x) + dx, 0, BOY.x - 1), clampi(int(q.y) + dy, 0, BOY.y - 1), Color(0, 1, 0))
	r["dE_ust"] = (lt - lust).length()
	r["dE_yan"] = (lt - lyan).length()
	r["dL_ust"] = lt.x - lust.x
	r["dL_yan"] = lt.x - lyan.x
	# kenar kontrastı: üst ve yan kenar (alt kenar = kirpik çizgisi hariç): içte 3 px, dışta 3 px halka
	var ic_t := 0.0
	var ic_n := 0
	var dis_t := 0.0
	var dis_n := 0
	for p: Vector2i in maske:
		if p.y > cy:
			continue
		var kenar := false
		for d in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0)]:
			if not maske.has(p + d):
				kenar = true
		if not kenar:
			continue
		for d in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0)]:
			if maske.has(p + d):
				continue
			for s in range(1, 4):
				var qi: Vector2i = p - d * s
				if maske.has(qi):
					ic_t += _lab(kap.get_pixel(qi.x, qi.y)).x
					ic_n += 1
				var qo: Vector2i = p + d * s
				if qo.x >= 0 and qo.y >= 0 and qo.x < BOY.x and qo.y < BOY.y and not maske.has(qo):
					dis_t += _lab(kap.get_pixel(qo.x, qo.y)).x
					dis_n += 1
	if ic_n > 0 and dis_n > 0:
		r["kenar"] = absf(ic_t / ic_n - dis_t / dis_n) / maxf(dis_t / dis_n, 1.0)
	# kirpik: orta sütunda kapak alt kenarındaki koyu (kapak L'sinden 20 koyu) piksel sayısı
	var alt := -1
	for yy in range(y1, y0, -1):
		if maske.has(Vector2i(int(c.x), yy)):
			alt = yy
			break
	var kp := 0
	if alt > 0:
		for yy in range(alt, maxi(alt - 12, y0), -1):
			if maske.has(Vector2i(int(c.x), yy)) and _lab(kap.get_pixel(int(c.x), yy)).x < lt.x - 20.0:
				kp += 1
	r["kirpik"] = kp
	return r


## Dünya noktası → çizilmiş karenin pikseli (görünür alan 1280×720 projede gerdirilir; kare BOY boyutunda)
func _ekran(p: Vector3) -> Vector2:
	return kam.unproject_position(p) * (float(BOY.x) / get_viewport().get_visible_rect().size.x)
