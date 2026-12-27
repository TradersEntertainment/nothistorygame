extends Node3D
## w19t ölçü (plan adım 18, Theodoros yen içi ve yen ucu). Stüdyo, sabit adım (--fixed-fps 15):
##   jest (avuç-yukarı JEST_MODEL pozları zorlanır) -> birak (konuşma biter, kol iner) -> dinlen (Tripo idle'a dönüş)
##   -> yuru (yuru=SN verilirse: ileri yürüyüş, ayak_kayma.gd gibi konum her kare ilerletilir).
## Her ölçü karesinde:
##   YEN İÇİ PARLAKLIĞI: aynı karede iki görüntü (aynı dünya): olağan görüntü ve maske görüntüsü (yalnız maske ağı,
##   ışıksız köşe rengi: kol başına yen içi / yenin dış kumaşı). Oran = yen içi piksellerinin ortalama parlaklığı / dış
##   kumaşın ortalama parlaklığı (kenar pikselleri atılır). Sınıflama dinlenmede, ağ uzayında (deri bağ pozlarıyla):
##   kolun zincirine > 0,5 bağlı, ön kol ekseninde t = 0,45..1,0 (dirsekten bileğe), eksenden > 0,28 ön kol boyu uzak,
##   normali eksene ya da ele dönük köşeler yen içi; t 0,1..0,9, > 0,4 boy uzak, normali dışa dönük olanlar dış kumaş.
##   YEN UCU / KUTU: kutu_olc() (aşağıda; çürütücü tv1 kutu_olc.py ile aynı tanım: yen r > 0,3 ön kol boyu, dışbükey zarf,
##   0,5 cm). Eski ölçü (geniş yen r > 0,45, kutu silindiri) yenin ağzını görmüyordu: 10a konuşmada 2,9 cm giren dudak 0
##   çıkıyordu. Yen sarkma açısı (L_sark/R_sark).
##   OYUN İÇİ KABUL: kutu_olc(kişi) şerit aracının (w18 araç yakin_dizi.gd, depoda değil) kare ölçüsünden çağrılır:
##   _olc sonunda `if OS.has_environment("DIZI_YENKUTU"): o["yk"] = load("res://tests/_w19t/yen_olc.gd").kutu_olc(c)`
##   (w19/t ölçüm projesinde kurulu). Ölçüt: 10a Theodoros konus, konus2, bos, bos2 (ve 23) bütün karelerde L ve R giren 0
##   (DIZI_YENKUTU=1 DIZI_PROJ=<ölçüm projesi> dizi.sh <çıktı> 10a theodoros).
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 15 res://tests/_w19t/yen_olc.tscn --
##   kareler=<dizin> [ortam=arsiv|kum] [kayit=1] [jest=0,2,3] [dinlen=1] [tohum=N] [yuru=SN]
## GDeri ağ disk önbelleği anahtarı ortam bayraklarını içermez: bayrakla karşılaştırmada GDERI_AG0=1.

const GDERI := preload("res://scripts/npc/g_deri.gd")
const MASKE_KATMAN := 1 << 19
const BOY := Vector2i(800, 600)
## Kutu ölçüsünün destek yönü sayısı (Fibonacci küresi, komşu aralığı ~10°): yönlerle kurulan çokyüzlü zarfı en çok ~1,6 mm
## aşar (kutu boyu 24 cm × (1 − cos 5°)); giren eşiği tv1 ile aynı 0,5 cm
const KUTU_YON := 400
const KUTU_DERIN := 0.005
## Yürüyüş hızı (m/sn): GDeri yürüme eşiği 0,35'in üstünde, Theodoros yürüme klibinin doğal hızı (_v_walk 0,9)
const YURU_HIZ := 0.9

var _kisi: Person
var _g
var _vp_a: SubViewport
var _vp_m: SubViewport
var _kam_a: Camera3D
var _kam_m: Camera3D
var _dir := ""
var _yen: Dictionary = {}        # yan ("L_"/"R_") -> köşe listesi (geniş yen)
var _deri: Dictionary = {}       # mi -> [v, bo, we, bpv, bb(bağ->kemik), skin]
var _say := 0
var _yuru_v := 0.0               # > 0: kişi her kare ileri (ölçü kareleri beklenirken de yürüyüş kesilmez)
static var _ks := {}             # ağ kimliği -> [kutu, L yen, R yen] köşe dizinleri (GDeri ağında, yüzeyler art arda)
static var _yon := PackedVector3Array()


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	_dir = _arg("kareler", "/tmp/yen_olc")
	# tohum=N: rastgelelik (salınım evresi, bakış, jest seçimi) koşudan koşuya aynı
	if _arg("tohum") != "":
		seed(int(_arg("tohum")))
	DirAccess.make_dir_recursive_absolute(_dir)
	if _arg("ortam", "arsiv") == "kum":
		KumOva.kur(self)
	else:
		_arsiv()
	_kisi = Person.new({"coat": Color("5a3a6a"), "pants": Color("3a2a4a"), "hat": "kamelaukion", "robe": Color("5a3a6a")})
	_kisi.set_meta("spk", "SPK_THEODOROS")
	_kisi.set_meta("no_chat", true)
	add_child(_kisi)
	for i in 10:
		await get_tree().physics_frame
	_g = _kisi.get_node_or_null("GDeri")
	if _g == null or not _g.giyili():
		print("YENOLC HATA gderi yok")
		get_tree().quit(1)
		return
	print("YENOLC model=%s" % _g.ad)
	_vp_kur()
	_maske_kur()
	# Dinlenme (Tripo idle) 2 sn
	for i in 30:
		await get_tree().physics_frame
	await _olc("dinlen0", 0.0)
	var gis: Array = []
	for s in _arg("jest", "0,2,3").split(","):
		gis.append(int(s))
	_kisi.talking = true
	for gi: int in gis:
		for i in 30:
			_jest_zorla(gi)
			await get_tree().process_frame
		await _olc("jest%d" % gi, 0.0)
	# Konuşma biter: kol iner (her kare ölçü, 1,6 sn)
	_kisi.talking = false
	for i in 24:
		await get_tree().process_frame
		await _olc("birak", (i + 1) / 15.0)
	for n in int(_arg("dinlen", "1")):
		for i in 45:
			await get_tree().process_frame
		await _olc("dinlen%d" % (n + 1), 1.6 + 3.0 * (n + 1))
	# Yürüyüş: 0,8 sn ısınma (hız ve klip oturur), sonra her 4 karede (0,27 sn) ölçü
	var ys := float(_arg("yuru", "0"))
	if ys > 0.0:
		_yuru_v = YURU_HIZ
		for i in 12:
			await get_tree().process_frame
		for n in int(ys * 15.0 / 4.0):
			for i in 4:
				await get_tree().process_frame
			await _olc("yuru", 0.8 + (n + 1) * 4.0 / 15.0)
		_yuru_v = 0.0
	print("YENOLC BITTI kare=%d" % _say)
	get_tree().quit()


func _process(delta: float) -> void:
	if _yuru_v > 0.0 and _kisi != null:
		_kisi.position += _kisi.global_basis.z * _yuru_v * delta


## 10a arşivi gibi ışık (chapter10a._make_env + mum ışıkları + tavandan gün ışığı)
func _arsiv() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("1a1410")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c89868")
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.4
	we.environment = e
	add_child(we)
	for p in [Vector3(1.6, 1.2, 1.2), Vector3(-1.4, 1.2, 1.4), Vector3(0.5, 1.5, -1.5)]:
		var l := OmniLight3D.new()
		l.position = p
		l.light_color = Color("ffc070")
		l.light_energy = 1.0
		l.omni_range = 6.0
		add_child(l)
	var sh := SpotLight3D.new()
	sh.position = Vector3(0.5, 6.6, 1.0)
	sh.rotation_degrees = Vector3(-90, 0, 0)
	sh.spot_angle = 40.0
	sh.spot_range = 10.0
	sh.light_energy = 2.0
	sh.light_color = Color("fff0d8")
	add_child(sh)
	var zemin := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	zemin.mesh = pm
	var zm := StandardMaterial3D.new()
	zm.albedo_color = Color("8a6a48")
	zemin.material_override = zm
	add_child(zemin)


func _jest_zorla(gi: int) -> void:
	var r: Rig = _kisi.rig
	if not r.model_kol:
		return
	var j: Array = Rig.JEST_MODEL[gi]
	r._gesture = Vector4(j[0], r.arm_rest_z + j[1], j[2], -r.arm_rest_z - j[3])
	r._gesture_el = Vector2(j[4], j[5])
	r._gesture_ek = Vector4(j[6], j[7], j[8], j[9])
	r._gesture_t = 100.0


func _vp_kur() -> void:
	_vp_a = SubViewport.new()
	_vp_a.size = BOY
	_vp_a.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_a.world_3d = get_viewport().world_3d
	add_child(_vp_a)
	_kam_a = Camera3D.new()
	_kam_a.cull_mask = 0xFFFFF & ~MASKE_KATMAN
	_kam_a.fov = 38.0
	_vp_a.add_child(_kam_a)
	_vp_m = SubViewport.new()
	_vp_m.size = BOY
	_vp_m.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_m.world_3d = get_viewport().world_3d
	add_child(_vp_m)
	_kam_m = Camera3D.new()
	_kam_m.cull_mask = MASKE_KATMAN
	_kam_m.fov = 38.0
	var me := Environment.new()
	me.background_mode = Environment.BG_COLOR
	me.background_color = Color.BLACK
	me.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_kam_m.environment = me
	_vp_m.add_child(_kam_m)


## Maske ağı: GDeri'nin işlediği ağın kopyası, köşe rengi sınıf rengi; aynı iskelet ve deri
func _maske_kur() -> void:
	var sk: Skeleton3D = _g.skel
	var renk := {"L_ic": Color(1, 0, 0), "L_dis": Color(0, 1, 0), "R_ic": Color(0, 0, 1), "R_dis": Color(1, 1, 0)}
	for c in _g.model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null or not mi.visible:
			continue
		var skin := mi.skin
		var bb := PackedInt32Array()
		for b in skin.get_bind_count():
			var bi := skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(skin.get_bind_name(b))
			bb.append(bi)
		var am := ArrayMesh.new()
		var sinif_say := {}
		var en: float = 1.0 if _g.ad in GDERI.EN_KOL_YOK else _g.en_carpan()
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			if not (arr[Mesh.ARRAY_BONES] is PackedInt32Array):
				continue
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var bpv := bo.size() / maxi(v.size(), 1)
			_deri[mi] = [v, bo, we, bpv, bb, skin]
			var cl := PackedColorArray()
			cl.resize(v.size())
			cl.fill(Color(0.02, 0.02, 0.02))
			for y in ["L_", "R_"]:
				var fb := sk.find_bone(y + "Forearm")
				var hb := sk.find_bone(y + "Hand")
				# Ağ uzayında kemik başları (bağ pozunun tersi)
				var E := _bas_ag(skin, sk, fb)
				var H := _bas_ag(skin, sk, hb)
				var L := E.distance_to(H)
				var ax := (H - E) / L
				var yen: Array = []
				for k in v.size():
					var wk := 0.0
					for j in bpv:
						var w := we[k * bpv + j]
						if w <= 0.0:
							continue
						var bi := bb[bo[k * bpv + j]]
						if bi >= 0 and sk.get_bone_name(bi).begins_with(y) and not _bacak(sk.get_bone_name(bi)):
							wk += w
					if wk <= 0.5:
						continue
					var d := v[k] - E
					var t := d.dot(ax) / L
					var rv := d - ax * d.dot(ax)
					var r := rv.length() / L
					var rn := rv.normalized() if rv.length() > 1e-6 else Vector3.ZERO
					var nd := nr[k].dot(rn)
					var na := nr[k].dot(ax)
					if t > 0.45 and t < 1.0 and r > 0.28 and (nd < -0.3 or na > 0.5):
						cl[k] = renk[y + "ic"]
						sinif_say[y + "ic"] = int(sinif_say.get(y + "ic", 0)) + 1
					elif t > 0.1 and t < 0.9 and r > 0.4 and nd > 0.3:
						cl[k] = renk[y + "dis"]
						sinif_say[y + "dis"] = int(sinif_say.get(y + "dis", 0)) + 1
					if t > 0.2 and t < 1.08 and r / en > 0.3:
						yen.append(k)
				_yen[y] = [mi, yen]
			arr[Mesh.ARRAY_COLOR] = cl
			var bicim := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if bpv == 8 else 0
			var ar2 := []
			ar2.resize(Mesh.ARRAY_MAX)
			for ai in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS, Mesh.ARRAY_INDEX]:
				ar2[ai] = arr[ai]
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar2, [], {}, bicim)
			var mm := StandardMaterial3D.new()
			mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mm.vertex_color_use_as_albedo = true
			mm.cull_mode = BaseMaterial3D.CULL_DISABLED
			am.surface_set_material(am.get_surface_count() - 1, mm)
		var m2 := MeshInstance3D.new()
		m2.mesh = am
		m2.layers = MASKE_KATMAN
		mi.get_parent().add_child(m2)
		m2.transform = mi.transform
		m2.skin = skin
		m2.skeleton = m2.get_path_to(mi.get_node(mi.skeleton))
		print("YENOLC maske %s siniflar=%s yen=%s" % [mi.name, str(sinif_say),
			str({"L_": (_yen.get("L_", [null, []])[1] as Array).size(), "R_": (_yen.get("R_", [null, []])[1] as Array).size()})])


## OYUN İÇİ KUTU ÖLÇÜSÜ (çürütücü tv1 kutu_olc.py ile aynı tanım, çalışma zamanında derilenmiş ağdan; YAKINDIZI de
## DIZI_YENKUTU=1 ile çağırır). Sınıflar özgün içe aktarılmış ağda (ağ uzayı, EN'siz): kutu = dokusu kahverengi, kola
## < 0,05 bağlı, L kalça (6 yinelemede PCA ekseninden ortanca uzaklığın iki katı, en az 1,2 cm, dışı atılır); yen = yanın
## kol zincirine > 0,5 bağlı, ön kolda t 0,2..1,08, eksenden > 0,3 ön kol boyu. GDeri ağına UV ile eşlenir. Karede ağ
## derilenir (bake_mesh_from_current_skeleton_pose, dünya); kutu köşelerinin dışbükey zarfı KUTU_YON destek düzlemiyle;
## yen köşesi bütün düzlemlerin KUTU_DERIN içindeyse "giren", derinlik en yakın düzleme uzaklık.
## Dönüş {"L": [giren, derin_cm], "R": [...]}; kutu bulunamazsa {}.
static func kutu_olc(kisi: Node) -> Dictionary:
	var g = kisi.get_node_or_null("GDeri")
	if g == null or g.get("model") == null:
		return {}
	var mi: MeshInstance3D = null
	for c in (g.get("model") as Node).find_children("*", "MeshInstance3D", true, false):
		var m := c as MeshInstance3D
		if m.mesh != null and m.skin != null and m.is_visible_in_tree():
			mi = m
			break
	if mi == null:
		return {}
	var anahtar := mi.mesh.get_instance_id()
	if not _ks.has(anahtar):
		_ks[anahtar] = _kutu_sinif(str(g.get("ad")), mi)
	var sn: Array = _ks[anahtar]
	if (sn[0] as PackedInt32Array).size() < 30:
		return {}
	var bm := mi.bake_mesh_from_current_skeleton_pose()
	if bm == null:
		return {}
	var xf := mi.global_transform
	var v := PackedVector3Array()
	for si in bm.get_surface_count():
		v.append_array(bm.surface_get_arrays(si)[Mesh.ARRAY_VERTEX])
	var kp := PackedVector3Array()
	var c := Vector3.ZERO
	for i: int in sn[0]:
		kp.append(xf * v[i])
		c += kp[kp.size() - 1]
	c /= float(kp.size())
	var rmax := 0.0
	for q in kp:
		rmax = maxf(rmax, q.distance_to(c))
	if _yon.is_empty():
		for j in KUTU_YON:
			var z := 1.0 - 2.0 * (j + 0.5) / KUTU_YON
			var a := j * PI * (3.0 - sqrt(5.0))
			_yon.append(Vector3(cos(a) * sqrt(1.0 - z * z), z, sin(a) * sqrt(1.0 - z * z)))
	var h := PackedFloat32Array()
	h.resize(KUTU_YON)
	for j in KUTU_YON:
		var m := -INF
		for q in kp:
			m = maxf(m, _yon[j].dot(q))
		h[j] = m
	var out := {}
	for yi in 2:
		var giren := 0
		var derin := 0.0
		for i: int in sn[1 + yi]:
			var q := xf * v[i]
			if q.distance_to(c) > rmax:
				continue
			var dm := INF
			for j in KUTU_YON:
				dm = minf(dm, h[j] - _yon[j].dot(q))
				if dm <= KUTU_DERIN:
					break
			if dm > KUTU_DERIN:
				giren += 1
				derin = maxf(derin, dm)
		out["L" if yi == 0 else "R"] = [giren, snappedf(derin * 100.0, 0.1)]
	return out


## kutu_olc sınıfları: [kutu, L yen, R yen] GDeri ağı (yüzeyler art arda) köşe dizinleri
static func _kutu_sinif(ad: String, mi: MeshInstance3D) -> Array:
	var sonuc := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	var ps = load("res://assets/models/g/kadro/%s.glb" % ad)
	if not ps is PackedScene:
		return sonuc
	var n0: Node = (ps as PackedScene).instantiate()
	var omi: MeshInstance3D = null
	for ch in n0.find_children("*", "MeshInstance3D", true, false):
		if (ch as MeshInstance3D).mesh != null and (ch as MeshInstance3D).skin != null:
			omi = ch as MeshInstance3D
			break
	if omi == null:
		n0.free()
		return sonuc
	var osk := omi.get_node_or_null(omi.skeleton) as Skeleton3D
	var skin := omi.skin
	var ad_b := PackedStringArray()
	var bag := {}
	for b in skin.get_bind_count():
		var nm := skin.get_bind_name(b)
		if nm == "" and osk != null and skin.get_bind_bone(b) >= 0:
			nm = osk.get_bone_name(skin.get_bind_bone(b))
		ad_b.append(nm)
		bag[nm] = skin.get_bind_pose(b)
	var img: Image = null
	var malz := omi.get_active_material(0) as BaseMaterial3D
	if malz != null and malz.albedo_texture != null:
		img = malz.albedo_texture.get_image()
		if img != null and img.is_compressed():
			img.decompress()
	var V := PackedVector3Array()
	var UV := PackedVector2Array()
	var J := PackedInt32Array()
	var W := PackedFloat32Array()
	var bpv := 0
	for si in omi.mesh.get_surface_count():
		var arr := omi.mesh.surface_get_arrays(si)
		V.append_array(arr[Mesh.ARRAY_VERTEX])
		UV.append_array(arr[Mesh.ARRAY_TEX_UV])
		J.append_array(arr[Mesh.ARRAY_BONES])
		W.append_array(arr[Mesh.ARRAY_WEIGHTS])
	bpv = J.size() / maxi(V.size(), 1)
	n0.free()
	if img == null or bpv == 0:
		return sonuc
	var sinif := PackedByteArray()
	sinif.resize(V.size())
	# kutu adayları
	var aday := PackedInt32Array()
	for k in V.size():
		var tc := img.get_pixel(clampi(int(fposmod(UV[k].x, 1.0) * img.get_width()), 0, img.get_width() - 1),
			clampi(int(fposmod(UV[k].y, 1.0) * img.get_height()), 0, img.get_height() - 1))
		if not (tc.r > tc.g + 15.0 / 255.0 and tc.g > tc.b + 3.0 / 255.0 and tc.r < 230.0 / 255.0):
			continue
		var kol := 0.0
		for j in bpv:
			var nm := ad_b[J[k * bpv + j]] if J[k * bpv + j] < ad_b.size() else ""
			if nm.contains("arm") or nm.contains("Hand") or nm.contains("Thumb"):
				kol += W[k * bpv + j]
		if kol < 0.05 and V[k].x > 0.04 and V[k].y > 0.28 and V[k].y < 0.55:
			aday.append(k)
	for it in 6:
		if aday.size() < 3:
			break
		var m := Vector3.ZERO
		for k in aday:
			m += V[k]
		m /= float(aday.size())
		var ax := Vector3(0.0, 1.0, 0.0)
		for pi in 30:
			var nx := Vector3.ZERO
			for k in aday:
				nx += (V[k] - m) * (V[k] - m).dot(ax)
			ax = nx.normalized()
		var rr := PackedFloat32Array()
		for k in aday:
			var d := V[k] - m
			rr.append((d - ax * d.dot(ax)).length())
		var rs := rr.duplicate()
		rs.sort()
		var esik := maxf(2.0 * rs[rs.size() / 2], 0.012)
		var yeni := PackedInt32Array()
		for i in aday.size():
			if rr[i] < esik:
				yeni.append(aday[i])
		aday = yeni
	for k in aday:
		sinif[k] = 3
	for yi in 2:
		var y := "L_" if yi == 0 else "R_"
		if not bag.has(y + "Forearm") or not bag.has(y + "Hand"):
			continue
		var E: Vector3 = (bag[y + "Forearm"] as Transform3D).affine_inverse().origin
		var H: Vector3 = (bag[y + "Hand"] as Transform3D).affine_inverse().origin
		var L := E.distance_to(H)
		var ax := (H - E) / L
		for k in V.size():
			if sinif[k] == 3:
				continue
			var wk := 0.0
			for j in bpv:
				var nm := ad_b[J[k * bpv + j]] if J[k * bpv + j] < ad_b.size() else ""
				if nm.begins_with(y) and not _bacak(nm):
					wk += W[k * bpv + j]
			if wk <= 0.5:
				continue
			var d := V[k] - E
			var t := d.dot(ax) / L
			if t > 0.2 and t < 1.08 and (d - ax * d.dot(ax)).length() / L > 0.3:
				sinif[k] = 1 + yi
	var uvs := {}
	for k in V.size():
		if sinif[k] > 0:
			uvs[Vector2i(roundi(UV[k].x * 65536.0), roundi(UV[k].y * 65536.0))] = sinif[k]
	# (Array içindeki paketli dizi kopya döner: üç yerel dizi)
	var ku := PackedInt32Array()
	var ly := PackedInt32Array()
	var ry := PackedInt32Array()
	var n := 0
	for si in mi.mesh.get_surface_count():
		var auv: PackedVector2Array = mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_TEX_UV]
		for k in auv.size():
			var s: int = uvs.get(Vector2i(roundi(auv[k].x * 65536.0), roundi(auv[k].y * 65536.0)), 0)
			if s == 3:
				ku.append(n + k)
			elif s == 1:
				ly.append(n + k)
			elif s == 2:
				ry.append(n + k)
		n += auv.size()
	return [ku, ly, ry]


static func _bacak(n: String) -> bool:
	return n.contains("Thigh") or n.contains("Calf") or n.contains("Foot") or n.contains("Toe")


static func _bas_ag(skin: Skin, sk: Skeleton3D, bone: int) -> Vector3:
	for b in skin.get_bind_count():
		var bi := skin.get_bind_bone(b)
		if bi < 0:
			bi = sk.find_bone(skin.get_bind_name(b))
		if bi == bone:
			return skin.get_bind_pose(b).affine_inverse().origin
	return Vector3.ZERO


## Köşenin pozdaki dünya konumu (işlemcide doğrusal karışım derisi)
func _derile(mi: MeshInstance3D, k: int) -> Vector3:
	var d: Array = _deri[mi]
	var v: PackedVector3Array = d[0]
	var bo: PackedInt32Array = d[1]
	var we: PackedFloat32Array = d[2]
	var bpv: int = d[3]
	var bb: PackedInt32Array = d[4]
	var skin: Skin = d[5]
	var sk: Skeleton3D = _g.skel
	var p := Vector3.ZERO
	for j in bpv:
		var w := we[k * bpv + j]
		if w <= 0.0:
			continue
		var b := bo[k * bpv + j]
		var bi := bb[b]
		if bi < 0:
			continue
		p += (sk.get_bone_global_pose(bi) * (skin.get_bind_pose(b) * v[k])) * w
	return sk.global_transform * p


func _olc(faz: String, t: float) -> void:
	# Yen ucu / kutu (bu karenin pozu; tv1 tanımı)
	var yk := kutu_olc(_kisi)
	var kutu_s := "L=%d/%.1fcm R=%d/%.1fcm" % [yk["L"][0], yk["L"][1], yk["R"][0], yk["R"][1]] if not yk.is_empty() else "yok"
	# Yen sarkması: geniş yen köşelerinin ağırlık merkezinin ön kol eksenine dik yönü ile yerçekiminin (eksene dik
	# bileşeni) arası açı (derece; dinlenme T-pozunda yen aşağı sarkar: 0). Ön kol dikse (yerçekimi eksene koşut) "-".
	var sark := ""
	for y in ["L_", "R_"]:
		if not _yen.has(y):
			continue
		var sk: Skeleton3D = _g.skel
		var E: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(y + "Forearm")).origin
		var H: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(y + "Hand")).origin
		var fx := (H - E).normalized()
		var cm := Vector3.ZERO
		var mi: MeshInstance3D = _yen[y][0]
		for k: int in _yen[y][1]:
			cm += _derile(mi, k)
		cm /= float(maxi((_yen[y][1] as Array).size(), 1))
		var dv := (cm - E) - fx * (cm - E).dot(fx)
		var gv := Vector3.DOWN - fx * Vector3.DOWN.dot(fx)
		sark += " %ssark=%s" % [y, ("%+.0f" % rad_to_deg(dv.signed_angle_to(gv, fx))) if gv.length() > 0.3 and dv.length() > 1e-4 else "-"]
	# Yen içi parlaklığı: iki açı (on34 ve aynası)
	var od := YakinKare._odak(_kisi)
	var ileri := _kisi.global_basis.z
	var sag := _kisi.global_basis.x
	var sonuc := ""
	for aci in ["on34", "on34ayna"]:
		var s := 1.0 if aci == "on34" else -1.0
		var goz := od + sag * 0.8 * s + ileri * 1.7 + Vector3(0, 0.3, 0)
		_kam_a.look_at_from_position(goz, od, Vector3.UP)
		_kam_m.global_transform = _kam_a.global_transform
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var ia := _vp_a.get_texture().get_image()
		var im := _vp_m.get_texture().get_image()
		if _arg("kayit") == "1":
			ia.save_jpg(_dir.path_join("%02d_%s_%s.jpg" % [_say, faz, aci]), 0.9)
			im.save_png(_dir.path_join("%02d_%s_%s_m.png" % [_say, faz, aci]))
		sonuc += " %s[%s]" % [aci, _oran(ia, im)]
	var kb: int = _g.skel.find_bone("L_ThighTwist01")
	if _arg("kayit") == "1" and kb >= 0:
		# Kutunun yakını (kutu L kalçada, uyluk bükülme kemiğine bağlı): önden ve kişinin solundan, 0,7 m
		var kc: Vector3 = _g.skel.global_transform * _g.skel.get_bone_global_pose(kb).origin
		for e in [["kon", ileri * 0.7 + sag * 0.15], ["kyan", -sag * 0.7 + ileri * 0.25]]:
			_kam_a.look_at_from_position(kc + (e[1] as Vector3) + Vector3(0, 0.12, 0), kc + Vector3(0, 0.05, 0), Vector3.UP)
			_kam_a.fov = 45.0
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			_vp_a.get_texture().get_image().save_jpg(_dir.path_join("%02d_%s_%s.jpg" % [_say, faz, e[0]]), 0.9)
			_kam_a.fov = 38.0
	print("YENOLC faz=%s t=%.2f katman=%d kutu %s%s |%s" % [faz, t, _g.katman(), kutu_s, sark, sonuc])
	_say += 1


## Maske sınıfı: kanal eşikleri (0,5 üstü açık, 0,25 altı kapalı)
static func _sinif(c: Color) -> String:
	var r := c.r > 0.5
	var g := c.g > 0.5
	var b := c.b > 0.5
	if c.r < 0.25 and c.g < 0.25 and c.b < 0.25:
		return ""
	if r and not g and c.b < 0.25:
		return "L_ic"
	if g and not r and c.b < 0.25:
		return "L_dis"
	if b and c.r < 0.25 and c.g < 0.25:
		return "R_ic"
	if r and g and c.b < 0.25:
		return "R_dis"
	return "?"


func _oran(ia: Image, im: Image) -> String:
	var top := {}
	var say := {}
	var w := im.get_width()
	var h := im.get_height()
	for y in range(1, h - 1, 1):
		for x in range(1, w - 1, 1):
			var s := _sinif(im.get_pixel(x, y))
			if s == "" or s == "?":
				continue
			# Kenar pikseli atılır (dört komşu aynı sınıf)
			if _sinif(im.get_pixel(x - 1, y)) != s or _sinif(im.get_pixel(x + 1, y)) != s \
					or _sinif(im.get_pixel(x, y - 1)) != s or _sinif(im.get_pixel(x, y + 1)) != s:
				continue
			var c := ia.get_pixel(x, y)
			top[s] = float(top.get(s, 0.0)) + c.r * 0.3 + c.g * 0.59 + c.b * 0.11
			say[s] = int(say.get(s, 0)) + 1
	var out := ""
	for y in ["L_", "R_"]:
		var ni: int = say.get(y + "ic", 0)
		var nd: int = say.get(y + "dis", 0)
		var li: float = float(top.get(y + "ic", 0.0)) / maxf(ni, 1)
		var ld: float = float(top.get(y + "dis", 0.0)) / maxf(nd, 1)
		out += "%s ic=%dpx/%.3f dis=%dpx/%.3f oran=%s " % [y, ni, li, nd, ld, ("%.2f" % (li / ld)) if ni >= 30 and nd >= 30 else "-"]
	return out.strip_edges()
