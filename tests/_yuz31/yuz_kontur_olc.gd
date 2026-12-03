extends Node3D
## G31c (madde 4, DÜZELTME 1–4, 11): yüzde kontur çizgisi denetimi (motor içi, gündüz — gecede kontur zaten yok).
## Model başına önden (0°) ve 3/4 (0,8 rad) üç çizim: (a) yeni kontur (gölgelendirici + köşe maskesi, g_deri.gd ile aynı),
## (b) kontursuz, (c) eski kontur (StandardMaterial grow, maskesiz: G31b). Ölçüler:
##   yuz_koyu_a / yuz_koyu_c: iç yüzde (kaş üstü – alt dudak altı, göz ortalarından 0,3 göz arası dışa; 3/4'te uzak yanda
##     uzak göz ortasına dek) koyu (kontur) olup
##     kontursuz çizimde (b) olmayan piksel sayısı (= yüze taşan siyah çizgi/leke). Ölçüt: yuz_koyu_a = 0 (önden ve 3/4).
##   silue_a / silue_c: kontursuz çizimde arka plan olan ama kontur renginde piksel (= dış silüet konturu), yüz ön bölgesi
##     DIŞINDA (saç, şapka, kulak, çene, gövde; DÜZELTME 2). cizim_a / cizim_c: karedeki çizim çağrısı (yeni | eski kontur).
## Ölçüt: silue_a ≥ 0,95 × silue_c (silüet konturu yerinde).
##   yuz_profil_a / _c: aynı, yüz ön bölgesinin İÇİNDE (3/4'te burun/dudak profili): maskeyle bilerek inceldi, bilgi.
## Satır: KONTUROLC model=<ad> aci=<0|46> yuz_koyu_a= yuz_koyu_c= silue_a= silue_c= oran= [HATA=...]
## Son satır: KONTURTEST PASS|FAIL hata=N model=M. Kare: --cikti verilirse [c | a] yan yana (önce | sonra).
## Kullanım: xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 res://tests/_yuz31/yuz_kontur_olc.tscn --
##   [--model=a,b] [--cikti=/mutlak/klasor]

const Yuz := preload("res://scripts/npc/g_deri_yuz.gd")
const KONTUR := preload("res://assets/shaders/g_deri_kontur.gdshader")
const KADRO := "res://assets/models/g/kadro/"
const BOY := Vector2i(1600, 900)
const ONEMLI := "tolga2,hikmet,nihat,fatih,giustiniani2,imparator,hasan,halil,zaganos,notaras,niko2,biz_kadin,yakovos,theodoros,kadri,tellal,huseyin,grant,karaca_bey,cavus"

var kam: Camera3D
var olcu := {}
var hata := 0
var cikti := ""
var hata_im := false     # --isaret: sayılan koyu pikseller sonra karesinde mor (inceleme)


func _ready() -> void:
	var adlar: Array = Array(ONEMLI.split(","))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--model="):
			adlar = Array(a.substr(8).split(","))
		elif a.begins_with("--cikti="):
			cikti = a.substr(8)
		elif a == "--isaret":
			hata_im = true
	olcu = JSON.parse_string(FileAccess.get_file_as_string("res://tools/yuz/olcu.json"))
	if cikti != "":
		DirAccess.make_dir_recursive_absolute(cikti)
	get_viewport().size = BOY
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.32, 0.36, 0.42)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.8, 0.8, 0.82)
	env.ambient_light_energy = 0.95
	we.environment = env
	add_child(we)
	var isik := DirectionalLight3D.new()
	isik.rotation = Vector3(-0.6, 0.4, 0.0)
	isik.light_energy = 1.0
	add_child(isik)
	kam = Camera3D.new()
	kam.fov = 30.0
	add_child(kam)
	kam.current = true
	var n := 0
	for ad in adlar:
		if (olcu.get(str(ad), {}) as Dictionary).has("goz3"):
			await _model(str(ad))
			n += 1
	print("KONTURTEST %s hata=%d model=%d" % ["PASS" if hata == 0 else "FAIL", hata, n])
	get_tree().quit()


func _malzeme(m: Node3D, tur: int, olc: float) -> void:
	for nd in m.find_children("*", "MeshInstance3D", true, false):
		var mi := nd as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mm := (mi.mesh.surface_get_material(i) as BaseMaterial3D).duplicate() as BaseMaterial3D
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
			if tur == 0:
				var o := ShaderMaterial.new()
				o.shader = KONTUR
				o.set_shader_parameter("renk", Props.OUTLINE_COLOR)
				o.set_shader_parameter("buyume", Props.OUTLINE_WIDTH / maxf(olc, 0.01))
				mm.next_pass = o
			elif tur == 2:
				var o := StandardMaterial3D.new()
				o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				o.albedo_color = Props.OUTLINE_COLOR
				o.cull_mode = BaseMaterial3D.CULL_FRONT
				o.grow = true
				o.grow_amount = Props.OUTLINE_WIDTH / maxf(olc, 0.01)
				o.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
				mm.next_pass = o
			mi.set_surface_override_material(i, mm)


func _kare() -> Image:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	return im


## kontur pikseli: koyu lacivert-siyah (çizilmiş renk doğrusal/sRGB dönüşümünden bağımsız: en parlak kanal < 0,22)
func _kontur_mu(c: Color) -> bool:
	return maxf(c.r, maxf(c.g, c.b)) < 0.22


func _model(ad: String) -> void:
	var m := (load(KADRO + ad + ".glb") as PackedScene).instantiate() as Node3D
	add_child(m)
	m.scale = Vector3.ONE * 1.8      # oyundaki boy (GDeri olcek ≈ 1,8): kontur kalınlığı OUTLINE_WIDTH / ölçek oyundaki gibi
	# oyundaki ölçek (kadro ≈ 1,75 m; kontur kalınlığı OUTLINE_WIDTH / ölçek): GDeri ile aynı boy
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var ap := m.find_children("*", "AnimationPlayer", true, false)
	if not ap.is_empty():
		(ap[0] as AnimationPlayer).stop()
	var r: Dictionary = olcu[ad]
	var gx := sk.global_transform
	var olc := gx.basis.get_scale().y
	var ipd := float(r["ipd"]) * olc
	var gz: Array = r["goz3"]
	var az: Array = r["agiz3"]
	var kz: Array = r["kas3"]
	var g0 := gx * Vector3(gz[0][0], gz[0][1], gz[0][2])
	var g1 := gx * Vector3(gz[1][0], gz[1][1], gz[1][2])
	var a1 := gx * Vector3(az[1][0], az[1][1], az[1][2])
	var kust := gx * Vector3(kz[0][0], maxf(kz[0][1], kz[1][1]), kz[0][2])
	var orta := (g0 + g1) * 0.5
	var ileri := (gx.basis * Vector3(1, 0, 0)).normalized()
	var uzak := (ipd * 4.6) / (2.0 * tan(deg_to_rad(15.0)))
	var parcalar: Array = []
	for aci in [0.0, 0.8]:
		var hedef := orta + Vector3(0, -0.5 * ipd, 0)
		kam.global_position = hedef + ileri.rotated(Vector3.UP, aci) * uzak
		kam.look_at(hedef, Vector3.UP)
		var ims: Array = []
		var cagri := []
		for tur in [0, 1, 2]:
			_malzeme(m, tur, olc)
			ims.append(await _kare())
			cagri.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		# yüz bölgesi (ekranda): kaş üstü – alt dudak altı, göz dış köşeleri arası (göz ortası ± 0,45 ipd)
		var pk := _ekran(kust + Vector3(0, 0.1 * ipd, 0))
		var pa := _ekran(a1 + Vector3(0, -0.3 * ipd, 0))
		var p0 := _ekran(g0)
		var p1 := _ekran(g1)
		var bir := absf(p0.x - p1.x)
		# iç yüz: göz ortalarının 0,3 göz arası dışına dek; 3/4'te uzak yanda uzak gözün ortasında durur (ötesi yüzün
		# kendi silüeti: burun/kaş profili — silüet konturu, yüze taşan çizgi değil)
		var uzak_sol := kam.global_position.distance_to(g0) > kam.global_position.distance_to(g1)
		var pu := p0 if uzak_sol else p1
		var pn := p1 if uzak_sol else p0
		var yon := signf(pn.x - pu.x)
		var x0 := int(minf(pu.x - yon * (0.3 * bir if aci == 0.0 else 0.0), pn.x + yon * 0.3 * bir))
		var x1 := int(maxf(pu.x - yon * (0.3 * bir if aci == 0.0 else 0.0), pn.x + yon * 0.3 * bir))
		if OS.has_environment("KONTUR_AYRINTI"):
			print("KONTURDBG im=%s orta=%s kare=%s bir=%.1f" % [(ims[0] as Image).get_size(), _ekran(orta), get_viewport().get_visible_rect().size, bir])
		var ya: Image = ims[0]
		var yb: Image = ims[1]
		var yc: Image = ims[2]
		var arka := yb.get_pixel(2, 2)     # arka plan (köşe pikseli; viewport rengi doğrusal/sRGB farkından bağımsız)
		var koyu_a := 0
		var koyu_c := 0
		for yy in range(int(pk.y), int(pa.y)):
			for x in range(maxi(x0, 0), mini(x1, BOY.x)):
				if yy < 0 or yy >= BOY.y:
					continue
				var b := yb.get_pixel(x, yy)
				if _kontur_mu(b):
					continue     # kontursuz çizimde de koyu (saç, bıyık, göz bebeği): kontur değil
				# yüz pikseli (kontursuzda arka plan değil)
				if absf(b.r - arka.r) + absf(b.g - arka.g) + absf(b.b - arka.b) < 0.03:
					continue
				if _kontur_mu(ya.get_pixel(x, yy)):
					koyu_a += 1
					if hata_im:
						ya.set_pixel(x, yy, Color(1, 0, 1))
				if _kontur_mu(yc.get_pixel(x, yy)):
					koyu_c += 1
		# silüet: yüz ön bölgesi (maskenin bölgesi: kaş üstü – alt dudak altı, göz dış köşeleri + 0,6 göz arası) DIŞI
		# (saç, şapka, kulak, çene, gövde) ve İÇİ (3/4'te yüz profili: burun, dudak) ayrı sayılır
		var fx0 := minf(p0.x, p1.x) - 0.6 * bir / maxf(cos(aci), 0.5)
		var fx1 := maxf(p0.x, p1.x) + 0.6 * bir / maxf(cos(aci), 0.5)
		var sil_a := 0
		var sil_c := 0
		var syuz_a := 0
		var syuz_c := 0
		for yy in range(0, BOY.y, 2):
			for x in range(0, BOY.x, 2):
				var b := yb.get_pixel(x, yy)
				if absf(b.r - arka.r) + absf(b.g - arka.g) + absf(b.b - arka.b) >= 0.03:
					continue
				var yuzde := yy > pk.y and yy < pa.y and x > fx0 and x < fx1
				if _kontur_mu(ya.get_pixel(x, yy)):
					if yuzde:
						syuz_a += 1
					else:
						sil_a += 1
				if _kontur_mu(yc.get_pixel(x, yy)):
					if yuzde:
						syuz_c += 1
					else:
						sil_c += 1
		var oran := float(sil_a) / maxf(sil_c, 1)
		var sorun := []
		if koyu_a > 0:
			sorun.append("yuz_koyu")
		if oran < 0.95:
			sorun.append("silue")
		print("KONTUROLC model=%s aci=%d yuz_koyu_a=%d yuz_koyu_c=%d silue_a=%d silue_c=%d oran=%.3f yuz_profil_a=%d yuz_profil_c=%d cizim_a=%d cizim_c=%d%s" % [ad,
			roundi(rad_to_deg(aci)), koyu_a, koyu_c, sil_a, sil_c, oran, syuz_a, syuz_c, cagri[0], cagri[2], "" if sorun.is_empty() else " HATA=" + ",".join(sorun)])
		if not sorun.is_empty():
			hata += 1
		if cikti != "":
			var c := _ekran(orta + Vector3(0, -0.5 * ipd, 0))
			var rc := Rect2i(int(c.x) - 330, int(c.y) - 400, 660, 800).intersection(Rect2i(Vector2i.ZERO, BOY))
			parcalar.append([yc.get_region(rc), ya.get_region(rc)])
	if cikti != "":
		var w: int = (parcalar[0][0] as Image).get_width()
		var h: int = (parcalar[0][0] as Image).get_height()
		var sayfa := Image.create(w * 4, h, false, Image.FORMAT_RGB8)
		for i in parcalar.size():
			sayfa.blit_rect(parcalar[i][0], Rect2i(0, 0, w, h), Vector2i(w * (2 * i), 0))
			sayfa.blit_rect(parcalar[i][1], Rect2i(0, 0, w, h), Vector2i(w * (2 * i + 1), 0))
		sayfa.save_jpg(cikti.path_join("kontur_%s.jpg" % ad), 0.9)
	m.queue_free()
	await get_tree().process_frame


## Dünya noktası → çizilmiş karenin pikseli (görünür alan 1280×720 projede gerdirilir; kare BOY boyutunda)
func _ekran(p: Vector3) -> Vector2:
	return kam.unproject_position(p) * (float(BOY.x) / get_viewport().get_visible_rect().size.x)
