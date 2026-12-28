class_name IstOrdugahYonetici
extends Node3D
## Ordugâh akışı: her öğe başta lod 2 (uzak siluet) kurulur; kameraya yaklaştıkça lod 1 → 0 (zaman dilimli, karede ≤ 1 yapı).
## Kameradan uzaklaşınca bir alt ayrıntıya döner (bellek). v2 dünyasında IstOrdugah.attach() bunu ekler.

const K = preload("res://scripts/world/ist/ordugah_kit.gd")
const HIZLI := preload("res://scripts/world/ist/hizli_pisir.gd")
const DEPO := preload("res://scripts/world/ist/v2_depo.gd")
const OCAK := preload("res://scripts/world/ist/ordugah_ocak.gd")
const KY := preload("res://scripts/world/ist/ordugah_kayit.gd")
const KurPayi := preload("res://scripts/veri/kur_payi.gd")

var gece := false
var items: Array = []
var kuyruk: Array = []            # [öğe indeksi, lod]
var _t := 0.0
var _hazir_lod2 := false
## Yakın lod eşikleri (öğe yarıçapına eklenir; dünya metre)
var lod0_m := 120.0           # ŞEHİR-3: 230 → 120 (sık çadır denizinde yakın katman 4–5 M üçgen oluyordu)
var lod1_m := 450.0           # 800 → 450 (ötesi hücre başına pişmiş uzak ağ)
const BUTCE_US := 9000
var butce_us := BUTCE_US
var kurulan := 0
var kur_ms := {}                  # ORDUGÂH-4: tür_lod → en uzun tek kurulum (ms)
var bakan: Node3D                 # yoksa etkin kamera


## Uzak katman (ŞEHİR-3): öğelerin lod 2'si açılışta kurulup HÜCRE başına tek ağa pişirilir (önce öğe başına 3–5 çizim:
## şehrin ortasından bile ~500 çizim). Hücre yakına gelince (lod1_m + hücre yarıçapı) içindeki öğeler tek tek lod 1/0
## kurulur, hepsi kurulunca hücre ağı gizlenir; uzaklaşınca öğeler boşaltılır, hücre ağı yine görünür.
const HUCRE := 320.0
var hucreler: Array = []          # {c: Vector2, r, mi: MeshInstance3D, idx: [i]}
var uzak_ms := 0


func kur(plan: Array) -> void:
	add_to_group("kurulum_akisi")
	# yeniden kurulum (IstBaglama._temizle öğe listesini süzüp yeniden çağırır): eski hücre ağları kalkar
	for h: Dictionary in hucreler:
		if is_instance_valid(h["mi"]):
			(h["mi"] as Node).queue_free()
	hucreler.clear()
	kuyruk.clear()
	items = plan
	KY.hazirla(gece)
	for it: Dictionary in items:
		it.erase("ky")
	var t0 := Time.get_ticks_msec()
	OCAK.duman_saati(1.0 if gece else 0.0)
	var by := {}
	for i in items.size():
		LoadingScreen.nabiz("ordugah")
		var it: Dictionary = items[i]
		var p: Vector2 = it["pos"]
		it["y"] = IstGeo.h(p.x, p.y)
		it["lod"] = 2
		it["host"] = null
		var ck := Vector2i(floori(p.x / HUCRE), floori(p.y / HUCRE))
		if not by.has(ck):
			by[ck] = []
		by[ck].append(i)
	var onb := {}            # ortak ağların açılmış yüzeyleri (çadır, kazık, kişi: bütün hücrelerde aynı ağlar)
	var depodan := 0
	# Açık dünya P7: pişmiş hücreler diskte de saklanır (aynı bölge ikinci kez açılınca çadırlar yeniden kurulup pişirilmez)
	var ims := {}
	var eksik := false
	for ck: Vector2i in by:
		LoadingScreen.nabiz("ordugah")
		ims[ck] = DEPO.ordu_imza(items, by[ck], Vector2((ck.x + 0.5) * HUCRE, (ck.y + 0.5) * HUCRE), HUCRE, gece)
		eksik = eksik or DEPO.ordu_al(ims[ck]).is_empty()
	var ob_imza := _ob_imza(ims.values()) if eksik else ""
	var ob: Variant = IstSokak.onbellek_oku("ordu", ob_imza) if eksik else null
	var diskten := 0
	for ck: Vector2i in by:
		LoadingScreen.nabiz("ordugah")
		var cen := Vector2((ck.x + 0.5) * HUCRE, (ck.y + 0.5) * HUCRE)
		var kap := HIZLI.new()
		var rmax := 0.0
		var ates_x: Array = []
		var im: int = ims[ck]
		var dp := DEPO.ordu_al(im)            # açık dünya P7: giden şehrin aynı hücresi
		if not dp.is_empty():
			depodan += 1
		elif ob is Dictionary and (ob as Dictionary).has(im):
			var od: Array = ob[im]
			var oa: ArrayMesh = null
			if not (od[0] as Array).is_empty():
				oa = ArrayMesh.new()
				oa.set("_surfaces", od[0])
			dp = [oa, od[1], od[2]]
			diskten += 1
		if not dp.is_empty():
			rmax = dp[1]
			ates_x = dp[2]
		for i: int in (by[ck] if dp.is_empty() else []):
			LoadingScreen.nabiz("ordugah")
			var it: Dictionary = items[i]
			var host := _kur_host(i, 2)
			var base := Transform3D(Basis(Vector3.UP, float(it["yaw"])), Vector3((it["pos"] as Vector2).x - cen.x, float(it["y"]), (it["pos"] as Vector2).y - cen.y))
			_pisir(host, base, kap, onb)
			# ORDUGÂH-5: gece uzak katmanda ocaklar ışıyan nokta (hücre başına tek çoklu ağ hale; ufka kadar ateş)
			if host.has_meta("ates"):
				for fp: Vector2 in host.get_meta("ates"):
					var wp := base * Vector3(fp.x, 0.0, fp.y)
					var gy := IstGeo.h(cen.x + wp.x, cen.y + wp.z)
					ates_x.append(Transform3D(Basis().scaled(Vector3.ONE * 7.0), Vector3(wp.x, gy + 0.9, wp.z)))
			host.free()
			rmax = maxf(rmax, (it["pos"] as Vector2).distance_to(cen) + float(it["r"]))
		var mi := MeshInstance3D.new()
		mi.name = "OrduUzak_%d_%d" % [ck.x, ck.y]
		if not dp.is_empty():
			mi.mesh = dp[0]
		elif not kap.bos():
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, kap.diziler(false))
			mi.mesh = am
		mi.material_override = _uzak_mat()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(cen.x, 0, cen.y)
		mi.set_meta("no_walk", true)
		add_child(mi)
		if not ates_x.is_empty():
			var g := Flame.scatter_glows(mi, ates_x, 1.25)
			g.name = "uzak_ateş"
			K.gece_dugum(g)
			g.visible = gece
		hucreler.append({"c": cen, "r": rmax, "mi": mi, "idx": by[ck], "yakin": false, "im": im, "ates": ates_x})
	uzak_ms = Time.get_ticks_msec() - t0
	print("ISTORDU uzak_hucre=%d ms=%d depodan=%d diskten=%d" % [hucreler.size(), uzak_ms, depodan, diskten])
	if eksik and not (ob is Dictionary):
		var veri := {}
		for hc: Dictionary in hucreler:
			var hm := (hc["mi"] as MeshInstance3D).mesh
			veri[hc["im"]] = [hm.get("_surfaces") if hm != null else [], hc["r"], hc["ates"]]
		IstSokak.onbellek_yaz("ordu", ob_imza, veri, true)


## Uzak ağın biçimini belirleyen betikler (kurucular, canlılar, kumaş, renk ortalaması) ve model kataloğu
const OB_BETIK := ["ordugah", "ordugah_cadir", "ordugah_cephe", "ordugah_donanma", "ordugah_kanat", "ordugah_kisi", "ordugah_kit", "ordugah_oba",
	"ordugah_ocak", "ordugah_otag", "ordugah_yapi", "ordugah_yapi2", "ordugah_yerleske", "ordugah_yonetici", "canli_kit", "kumas", "hizli_pisir"]

static func _ob_imza(ims: Array) -> String:
	var p: Array = []
	for b: String in OB_BETIK:
		p.append("res://scripts/world/ist/%s.gd" % b)
	for y: String in ["res://scripts/level/props.gd", "res://scripts/world/world1453.gd", "res://scripts/world/gmodel.gd", "res://scripts/npc/crowd.gd",
			"res://scripts/npc/hayvan_pisir.gd", "res://scripts/npc/hayvan_model.gd"]:
		p.append(y)
	var s := ims.duplicate()
	s.sort()
	return IstSokak.onbellek_imza(p + [s, IstOrdugah.tarih, str(GModel.katalog()).hash(), GModel.acik(), HUCRE])


static var _umat: StandardMaterial3D

static func _uzak_mat() -> StandardMaterial3D:
	if _umat == null:
		_umat = StandardMaterial3D.new()
		_umat.vertex_color_use_as_albedo = true
		_umat.vertex_color_is_srgb = true
		_umat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		_umat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_umat.roughness = 1.0
	return _umat


## n altındaki görünür ağları (MeshInstance3D ve MultiMesh örnekleri) kaba köşe renkli üçgen olarak ekler (hizli_pisir.gd)
static func _pisir(n: Node, xf: Transform3D, kap: HIZLI, onb: Dictionary) -> int:
	var cnt := 0
	for c in n.get_children():
		LoadingScreen.nabiz("ordugah")
		if c is Node3D and not (c as Node3D).visible:
			continue
		var cx := xf * ((c as Node3D).transform if c is Node3D else Transform3D.IDENTITY)
		if c is GeometryInstance3D and _parlak((c as GeometryInstance3D).material_override):
			continue
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null:
			var mi := c as MeshInstance3D
			if _parlak(mi.get_active_material(0)):
				continue
			var nb := cx.basis.inverse().transposed()
			for si in mi.mesh.get_surface_count():
				cnt += kap.ekle(HIZLI.acik(mi.mesh, si, onb), cx, nb, _renk(mi.get_active_material(si)), true) / 3
		elif c is MultiMeshInstance3D and (c as MultiMeshInstance3D).multimesh != null:
			var mm := (c as MultiMeshInstance3D).multimesh
			if mm.mesh == null:
				continue
			var mcol := _renk((c as MultiMeshInstance3D).material_override if (c as MultiMeshInstance3D).material_override else mm.mesh.surface_get_material(0))
			for k in mm.instance_count:
				var ic := mm.get_instance_color(k) if mm.use_colors else Color.WHITE
				var ox := cx * mm.get_instance_transform(k)
				var nb := ox.basis.inverse().transposed()
				for si in mm.mesh.get_surface_count():
					cnt += kap.ekle(HIZLI.acik(mm.mesh, si, onb), ox, nb, mcol * ic, true) / 3
		if c is Node3D and not (c is GeometryInstance3D):
			cnt += _pisir(c, cx, kap, onb)
	return cnt


## alev, ışık, saydam: pişmiş uzak ağa girmez
static func _parlak(m: Material) -> bool:
	if m is ShaderMaterial:
		return true
	if m is BaseMaterial3D:
		var bm := m as BaseMaterial3D
		return (bm.emission_enabled and bm.emission_energy_multiplier > 0.5) or (bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and bm.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR)
	return false


static func _renk(m: Material) -> Color:
	if m is BaseMaterial3D:
		var bm := m as BaseMaterial3D
		if bm.vertex_color_use_as_albedo:
			return Color.WHITE
		return bm.albedo_color * World1453._avg(bm.albedo_texture)
	return Color(0.8, 0.75, 0.65)


func _exit_tree() -> void:
	print("ISTORDU kayit %s kurulan=%d sigmayan=%s en_uzun=%s sure_us=%s ortak_ms=%s tarif_ms=%s" % [KY.say, kurulan, KY.neden, kur_ms, KY.sure, KY.ortak, KY.Kayit.tarif_ms])
	for it: Dictionary in items:
		_ky_birak(it)


func _cam_pos() -> Vector3:
	if bakan != null and is_instance_valid(bakan):
		return to_local(bakan.global_position)
	var c := get_viewport().get_camera_3d()
	if c != null:
		return to_local(c.global_position)
	return Vector3.ZERO


func _process(delta: float) -> void:
	_t += delta
	if _t > 0.4:
		_t = 0.0
		_planla()
	if kuyruk.is_empty():
		return
	var pay := butce_us if butce_us > BUTCE_US else KurPayi.al("ordugah", butce_us)      # sonda bütçeyi büyütebilir
	if pay <= 0:
		return
	var t0 := Time.get_ticks_usec()
	var bekleyen: Array = []      # kaydı iş parçacığında okunan ya da yarısı serilen öğeler: yerleri korunur
	for j in mini(kuyruk.size(), OKUMA_EN):
		if Time.get_ticks_usec() - t0 > pay / 2:
			break
		_iste(kuyruk[j][0], kuyruk[j][1])
	while not kuyruk.is_empty() and Time.get_ticks_usec() - t0 < pay and bekleyen.size() < OKUMA_EN:
		var q: Array = kuyruk.pop_front()
		if not _kur_item(q[0], q[1], maxi(pay - (Time.get_ticks_usec() - t0), 1)):
			bekleyen.append(q)
	if not bekleyen.is_empty():
		kuyruk = bekleyen + kuyruk
	KurPayi.ver(Time.get_ticks_usec() - t0)


## HIZ 44: kameranın şimdiki yerinde gereken bütün yakın katmanlar hemen kurulur (yükleme perdesi kapanmadan). Akışta tek öğe
## bölünemez: oyun açıldıktan sonra kare başına bir öğe 0,1-0,9 sn takılıyordu (13 şehir, ~40 öğe arka arkaya)
func akis_bitir() -> void:
	for tur in 40:
		_planla()
		if kuyruk.is_empty():
			return
		for q: Array in kuyruk:
			_iste(q[0], q[1], true)
		while not kuyruk.is_empty():
			LoadingScreen.nabiz("ordugah")
			var q: Array = kuyruk.pop_front()
			_kur_item(q[0], q[1], 0)


func _planla() -> void:
	var cp := _cam_pos()
	var istek: Array = []
	for h: Dictionary in hucreler:
		var dh := Vector2(cp.x, cp.z).distance_to(h["c"]) - float(h["r"])
		var lim := lod1_m * (1.15 if h["yakin"] else 1.0)
		h["yakin"] = dh < lim
		var hepsi := true
		for i: int in h["idx"]:
			var it: Dictionary = items[i]
			var p: Vector2 = it["pos"]
			var d := Vector2(cp.x, cp.z).distance_to(p)
			var r: float = it["r"]
			var want := 2
			var cur: int = it["lod"]
			var k0 := lod0_m + r
			if it["kind"] == "kanat":
				k0 = 55.0 + r          # ORDUGÂH-5: kumaş çadırlar yakında ~600 üçgen; çadır kanadı yakın katmana daha geç girer
			if cur == 0:
				k0 *= 1.15
			if h["yakin"]:
				want = 0 if d < k0 else 1
			if cur != want and not _kuyrukta(i):
				istek.append([d, i, want])
			if want < 2 and cur == 2:
				hepsi = false
		# hücrenin pişmiş uzak ağı: yakınken öğelerin hepsi kurulunca gizlenir (delik kalmaz), uzakta görünür
		(h["mi"] as MeshInstance3D).visible = not (h["yakin"] and hepsi)
	istek.sort_custom(func(a, b): return a[0] < b[0])
	for e in istek:
		if kuyruk.size() > 24:
			break
		kuyruk.append([e[1], e[2]])


func _kuyrukta(i: int) -> bool:
	for q in kuyruk:
		if q[0] == i:
			return true
	return false


## Öğenin o katmanının diskteki kaydını (ordugah_kayit.gd) iş parçacığında okumaya başlar
const OKUMA_EN := 6      # aynı anda en çok bu kadar kayıt okunur
func _iste(i: int, lod: int, acele := false) -> void:
	var it: Dictionary = items[i]
	if lod == 2 or it["lod"] == lod or int((it.get("ky", {}) as Dictionary).get("lod", -1)) == lod:
		return
	_ky_birak(it)
	var im := KY.imza(items, i, lod, _komsular(i))
	it["ky"] = {"lod": lod, "im": im, "o": KY.iste(im, acele)}


## Yarım kalan okuma ya da serim (istek değişti)
func _ky_birak(it: Dictionary) -> void:
	var s = (it.get("ky", {}) as Dictionary).get("s")
	if s != null and is_instance_valid(s.kok):
		s.kok.queue_free()
	it.erase("ky")


## us: bu iş için kalan süre (yalnız kayıttan serim bölünür), 0: bitene dek. false: sürüyor, sonraki karede yine çağrılır
func _kur_item(i: int, lod: int, us := 0) -> bool:
	var it: Dictionary = items[i]
	if it["lod"] == lod:
		_ky_birak(it)
		return true
	if lod == 2:
		# uzak: hücrenin pişmiş ağı çizer; öğenin kendi katmanı boşaltılır (hücre ağı önce görünür olur)
		for h: Dictionary in hucreler:
			if i in (h["idx"] as Array):
				(h["mi"] as MeshInstance3D).visible = true
		var e2 = it["host"]
		if e2 != null and is_instance_valid(e2):
			(e2 as Node).queue_free()
		it["host"] = null
		it["lod"] = 2
		_ky_birak(it)
		return true
	var t0 := Time.get_ticks_usec()
	_iste(i, lod, us <= 0)
	var t1 := Time.get_ticks_usec()
	KY.sure["imza"] += t1 - t0
	var ky: Dictionary = it["ky"]
	var host: Node3D = null
	if ky["o"] != null:
		if not ky.has("s"):
			if us > 0 and not ky["o"].hazir():
				return false
			ky["s"] = KY.serim(ky["o"], self)
			KY.sure["oku"] += Time.get_ticks_usec() - t1
			t1 = Time.get_ticks_usec()
		var s = ky["s"]
		if s != null:
			var bitti: bool = s.adim(us)
			KY.sure["serim"] += Time.get_ticks_usec() - t1
			if not bitti:
				(s.kok as Node3D).visible = false      # bitene dek eski katman çizilir
				return false
			host = s.kok as Node3D
			host.visible = true
			KY.serildi(host)
	if host == null:
		host = _kur_host(i, lod)
		KY.yaz(ky["im"], "%s/%d" % [it["id"], lod], host)
	it.erase("ky")
	var dt := (Time.get_ticks_usec() - t0) / 1000.0
	var key := "%s_l%d" % [it["kind"], lod]
	kur_ms[key] = maxf(float(kur_ms.get(key, 0.0)), dt)
	var eski = it["host"]
	it["host"] = host
	it["lod"] = lod
	if eski != null and is_instance_valid(eski):
		(eski as Node).queue_free()
	kurulan += 1
	return true


## Öğenin alanına değen komşu yapılar (çadırlar onların çevresine konmaz): [yer, uzaklık] ve otağda [… , -yön, alan].
## ORDUGÂH-4: yalnız bu öğeye yakın yapılar sınanır (oba yerleşimi binlerce nokta sorar; önce her noktada bütün plan)
func _komsular(i: int) -> Array:
	var p: Vector2 = items[i]["pos"]
	var yakin: Array = []
	var hr: float = float(items[i]["r"]) + 6.0
	for j in items.size():
		var o: Dictionary = items[j]
		if o["kind"] == "kanat" or o["kind"] == "siper" or j == i:
			continue
		var otag := String(o["kind"]) == "otag"
		if (o["pos"] as Vector2).distance_to(p) < hr + float(o["r"]) + (24.0 if otag else 4.0):
			yakin.append([o["pos"], float(o["r"]) + 4.0])
			if otag:          # dikdörtgen zokağın köşelerindeki halka çadırları ve ocakları 60 m'lik dairenin dışına taşıyor
				(yakin[-1] as Array).append_array([-float(o["yaw"]), IstOrdugahOtag.ALAN])
	return yakin


func _kur_host(i: int, lod: int) -> Node3D:
	var it: Dictionary = items[i]
	var p: Vector2 = it["pos"]
	var host := Node3D.new()
	host.name = "%s_lod%d" % [it["id"], lod]
	var y: float = it["y"]
	host.position = Vector3(p.x, y, p.y)
	host.rotation.y = it["yaw"]
	add_child(host)
	var yaw: float = it["yaw"]
	var px := p.x
	var pz := p.y
	var py := y
	K.gece = gece
	K.zemin = func(x: float, z: float) -> float:
		var v := Vector3(x, 0, z).rotated(Vector3.UP, yaw)
		return IstGeo.h(px + v.x, pz + v.z) - py
	# kanat süzgeci: su, Galata içi, yarımada içi ve yapı çevreleri dışlanır (yerel x,z)
	var yakin := _komsular(i)
	var geo_onb := {}
	K.filtre = func(x: float, z: float) -> bool:
		var v := Vector3(x, 0, z).rotated(Vector3.UP, yaw)
		var wx := px + v.x
		var wz := pz + v.z
		# ORDUGÂH-4: kıyı/şehir sınaması 4 m'lik ızgarada önbellekli (oba yerleşimi binlerce nokta sorar)
		var ck := Vector2i(floori(wx / 4.0), floori(wz / 4.0))
		var geo_ok = geo_onb.get(ck)
		if geo_ok == null:
			geo_ok = not (IstGeo.su(wx, wz) or IstGeo.sehir_ici(wx, wz) or IstGeo.galata_ici(wx, wz))
			geo_onb[ck] = geo_ok
		if not geo_ok:
			return false
		var wp := Vector2(wx, wz)
		for o: Array in yakin:
			if (o[0] as Vector2).distance_to(wp) < float(o[1]):
				return false
			if o.size() > 2:
				var ol := Vector3(wp.x - (o[0] as Vector2).x, 0.0, wp.y - (o[0] as Vector2).y).rotated(Vector3.UP, o[2])
				if absf(ol.x) < (o[3] as Vector2).x and absf(ol.z) < (o[3] as Vector2).y:
					return false
		return true
	IstOrdugah.uret(it, host, lod)
	K.zemin = Callable()
	K.filtre = Callable()
	if lod == 2:
		remove_child(host)
	return host
