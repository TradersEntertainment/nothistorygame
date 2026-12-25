extends Node
## AÇIK DÜNYA P7 — v2 kurulumunun iki büyük kalemi: anıt ön pişirmesi ve ordugâhın uzak ağı. Eski ve yeni pişirme AYNI süreçte,
## aynı parçalarda yan yana: süre ve çıktı eşitliği (köşe, dizin, yer, yön, renk, uzaklık ağları).
## bassiz.sh res://tests/_cevre/v2_profil.tscn [adim=4] [is=anit|ordu|isin (ordusil=1)] [kur=1: anıt başına kurma süresi, iki kez] [ev=1: önce soğuk ev ağının parçaları]
const ESKI := preload("res://tests/_cevre/v2/eski_pisir.gd")
const HIZLI := preload("res://scripts/world/ist/hizli_pisir.gd")
var a := {}
var ist := {}


func _ready() -> void:
	for s in OS.get_cmdline_user_args():
		if s.contains("="):
			a[s.get_slice("=", 0).trim_prefix("--")] = s.get_slice("=", 1)
	IstSehir.on_pisirme = false
	IstSehir.parcalar_acik = false
	_kos.call_deferred()


func _say(k: String, us: float) -> void:
	ist[k] = float(ist.get(k, 0.0)) + us


func _kos() -> void:
	var sah: Node3D = (load("res://tests/_cevre/v2/chapter23.gd") as GDScript).new()
	get_tree().root.add_child(sah)
	var t0 := Time.get_ticks_msec()
	if a.has("ev"):
		_ev()
	if a.get("is", "anit") == "anit":
		var sr := ByzCity.SUR_RECT
		sr.size.x = IstBaglama.SurHub.HUB_IC_X - sr.position.x
		World1453.build(sah, "byz_walls", [sr, ByzCity.saray_rect()], false)
		print("PROFIL v2_hafif_ms=%d" % (Time.get_ticks_msec() - t0))
		if a.has("kur"):
			_kur()
		else:
			_anit()
		_doku()
	elif a["is"] == "isin":
		_isin(sah)
	else:
		_ordu(sah)
	print("PROFIL BITTI")
	get_tree().quit()


func _anit() -> void:
	var s := IstSehir.active
	var adim := int(a.get("adim", "4"))
	var n_a := 0
	var n_h := 0
	var i_a := 0
	var i_h := 0
	var bozuk := 0
	var enb: Array = []
	for it: Dictionary in s.items:
		var mod := String(it.get("mod", ""))
		var id := String(it["id"])
		var hat := it.has("hat") or id.begins_with("kose_")
		if not hat and mod == "v2" and not id.begins_with("mese_") and not id in ["ayasofya", "blakherna", "bozdogan", "zincir", "hub_sehir", "hub_saray", "meydan_aya_cevre"]:
			continue
		if hat:
			i_h += 1
			if i_h % (adim * 4) != 1:
				continue
			n_h += 1
		else:
			i_a += 1
			if i_a % adim != 1 % adim:
				continue
			n_a += 1
		for lod: int in ([1] if hat else [1, 0]):
			var tur := ("hat" if hat else "anit") + "_l%d" % lod
			var n := Node3D.new()
			(it["holder"] as Node3D).add_child(n)
			var t := Time.get_ticks_usec()
			if it.has("make"):
				(it["make"] as Callable).call(n, lod)
			elif it.has("gm"):
				s._gm_etek(n, it, lod)
			else:
				if it.has("gm_parca"):
					s._gm_govdesiz(id, true)
				(it["script"] as GDScript).call("build_" + id, n, float(it["k"]), lod)
				if it.has("gm_parca"):
					s._gm_govdesiz(id, false)
			var t1 := Time.get_ticks_usec()
			if not it.has("hat") and mod != "doku":
				s._kursun(n)
			_say(tur + " p_kursun", Time.get_ticks_usec() - t1)
			if s._paletli(it):
				var tp := Time.get_ticks_usec()
				_palet_isit(n, tur)
				_say(tur + " p_isit", Time.get_ticks_usec() - tp)
				IstSehir.ESER.palet(n)
			var t2 := Time.get_ticks_usec()
			var me: Array = mods.get_or_add(mod if not mod.is_empty() else id, [0, 0, 0, 0])
			me[0] += 1
			me[1] += t1 - t
			me[2] += t2 - t1
			me[3] += n.find_children("*", "Node3D", true, false).size()
			_say(tur + " kur", t1 - t)
			_say(tur + " palet", t2 - t1)
			var list: Array = []
			for c in n.find_children("*", "MeshInstance3D", true, false):
				if (c as MeshInstance3D).mesh != null and (c as MeshInstance3D).visible and IstSehir._bakeable(c, n):
					list.append(c)
			_say(tur + " parca", list.size())
			if list.size() >= 3:
				bozuk += _kiyas(tur, id, list, n, lod >= 2, enb, t1 - t)
			n.free()
	enb.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	for e: Array in enb.slice(0, 12):
		print("PROFIL enb ", e)
	for k: String in mods:
		print("PROFIL mod %s n=%d kur=%.0f palet=%.0f dugum=%d" % [k, mods[k][0], mods[k][1] / 1000.0, mods[k][2] / 1000.0, mods[k][3]])
	_ertelileri_kiyas()
	print("PROFIL anit=%d/%d hat=%d/%d bozuk=%d" % [n_a, i_a, n_h, i_h, bozuk])
	for k: String in ist:
		print("PROFIL %-22s %.0f %s" % [k, ist[k] / (1.0 if k.ends_with("parca") or k.ends_with("kose") else 1000.0), "" if k.ends_with("parca") or k.ends_with("kose") else "ms"])


var mods := {}

## ESER.palet'in içindeki iki ağır iş ayrı ölçülsün: köşe renkli ağların kopyası ve desen dokuları (ikisi de önbelleğe girer)
func _palet_isit(n: Node3D, tur: String) -> void:
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null:
			continue
		var m := mi.material_override if mi.material_override != null else mi.get_active_material(0)
		if not (m is StandardMaterial3D):
			continue
		var t := Time.get_ticks_usec()
		if (m as StandardMaterial3D).vertex_color_use_as_albedo:
			IstSehir.ESER._ag_of(mi.mesh)
			_say(tur + " p_ag", Time.get_ticks_usec() - t)
			_say(tur + " p_ag_n kose", 1)
			t = Time.get_ticks_usec()
		if (m as StandardMaterial3D).albedo_texture != null:
			IstSehir.ESER._tex_of((m as StandardMaterial3D).albedo_texture)
			_say(tur + " p_doku", Time.get_ticks_usec() - t)


func _kiyas(tur: String, id: String, list: Array, n: Node3D, flat: bool, enb: Array, kur: int) -> int:
	var tut := Node3D.new()
	var t := Time.get_ticks_usec()
	var y: MeshInstance3D = World1453.bake(list, n, Transform3D.IDENTITY, tut, "Yeni", 0.05 if flat else 0.03, 0, flat)
	var t1 := Time.get_ticks_usec()
	var e: MeshInstance3D = ESKI.bake(list, n, Transform3D.IDENTITY, tut, "Eski", 0.05 if flat else 0.03, 0, flat)
	var t2 := Time.get_ticks_usec()
	_say(tur + " yeni", t1 - t)
	_say(tur + " eski", t2 - t1)
	enb.append([(t2 - t1) / 1000, (t1 - t) / 1000, kur / 1000, tur, id, list.size()])
	var fark := _fark(e.mesh, y.mesh)
	if e.mesh:
		for si in e.mesh.get_surface_count():
			_say(tur + " kose", (e.mesh as ArrayMesh).surface_get_array_len(si))
	# iş parçacıklı yol (World1453.erteli): ana iş parçacığında harcanan süre; çıktı _ertelileri_kiyas'ta karşılaştırılır
	t = Time.get_ticks_usec()
	World1453.erteli = true
	var r: MeshInstance3D = World1453.bake(list, n, Transform3D.IDENTITY, tut, "Erteli", 0.05 if flat else 0.03, 0, flat, null, false, true, true)
	World1453.erteli = false
	_say(tur + " erteli", Time.get_ticks_usec() - t)
	tut.remove_child(r)
	ert.append([tur + " " + id, r, e.mesh])
	tut.free()
	if fark != "":
		print("PROFIL FARK %s %s %s" % [tur, id, fark])
		return 1
	return 0


var ert: Array = []

func _ertelileri_kiyas() -> void:
	var t := Time.get_ticks_usec()
	var us := World1453.ertele_bitir()
	var son := Time.get_ticks_usec() - t
	var top := 0
	for u in us:
		top += u
	var k := 0
	for x: Array in ert:
		var f := _fark(x[2], (x[1] as MeshInstance3D).mesh)
		if f != "":
			k += 1
			print("PROFIL FARK ERTELI %s %s" % [x[0], f])
		(x[1] as Node).free()
	print("PROFIL erteli is=%d is_parcacigi_ms=%.0f sonda_bekleme_ms=%.0f farkli=%d" % [us.size(), top / 1000.0, son / 1000.0, k])


func _fark(e: Mesh, y: Mesh) -> String:
	if e == null or y == null:
		return "" if e == y else "biri yok"
	if e.get_surface_count() != y.get_surface_count():
		return "yuzey %d/%d" % [e.get_surface_count(), y.get_surface_count()]
	var r := ""
	for si in e.get_surface_count():
		var ea := e.surface_get_arrays(si)
		var ya := y.surface_get_arrays(si)
		var ev: PackedVector3Array = ea[Mesh.ARRAY_VERTEX]
		var yv: PackedVector3Array = ya[Mesh.ARRAY_VERTEX]
		var ei: int = e.surface_get_array_index_len(si)
		var yi: int = y.surface_get_array_index_len(si)
		if ei != yi:
			r += "s%d dizin %d/%d " % [si, ei, yi]
			continue
		if ev.size() != yv.size():
			r += "s%d kose %d/%d " % [si, ev.size(), yv.size()]
		# üçgen sırasıyla karşılaştır (köşe birleşmesi ayrışsa da görünen aynı mı)
		var ix: PackedInt32Array = ea[Mesh.ARRAY_INDEX]
		var iy: PackedInt32Array = ya[Mesh.ARRAY_INDEX]
		var en: PackedVector3Array = ea[Mesh.ARRAY_NORMAL]
		var yn: PackedVector3Array = ya[Mesh.ARRAY_NORMAL]
		var ec: PackedColorArray = ea[Mesh.ARRAY_COLOR]
		var yc: PackedColorArray = ya[Mesh.ARRAY_COLOR]
		var dv := 0.0
		var dn := 0.0
		var dc := 0.0
		for k in range(0, ei, maxi(1, ei / 6000)):
			var p := ix[k]
			var q := iy[k]
			dv = maxf(dv, ev[p].distance_to(yv[q]))
			dn = maxf(dn, en[p].distance_to(yn[q]))
			dc = maxf(dc, absf(ec[p].r - yc[q].r) + absf(ec[p].g - yc[q].g) + absf(ec[p].b - yc[q].b))
		_say("en_fark_yer_um", 0.0)
		ist["en_fark_yer_um"] = maxf(ist["en_fark_yer_um"], dv * 1e9)
		ist["en_fark_yon_1e6"] = maxf(float(ist.get("en_fark_yon_1e6", 0.0)), dn * 1e9)
		ist["en_fark_renk_1e6"] = maxf(float(ist.get("en_fark_renk_1e6", 0.0)), dc * 1e9)
		if dv > 0.0005 or dn > 0.002 or dc > 0.002:
			r += "s%d yer=%.5f yon=%.5f renk=%.5f " % [si, dv, dn, dc]
		var el: Array = RenderingServer.mesh_get_surface(e.get_rid(), si).get("lods", [])
		var yl: Array = RenderingServer.mesh_get_surface(y.get_rid(), si).get("lods", [])
		var es := _lodlar(el)
		var ys := _lodlar(yl)
		_say("lod_basamak kose", el.size())
		if es != ys:
			r += "s%d lod %s / %s " % [si, es, ys]
			_say("lod_farkli kose", 1.0)
	return r


## Uzaklık ağlarının dizin baytları (bu sürümde [kenar, bayt, kenar, bayt …] ya da sözlük dizisi)
static func _lodlar(v: Array) -> String:
	var s := ""
	for l: Variant in v:
		if l is Dictionary:
			s += "%d," % ((l as Dictionary)["index_data"] as PackedByteArray).size()
		elif l is PackedByteArray:
			s += "%d," % (l as PackedByteArray).size()
	return s


# ---------------------------------------------------------------- ordugâh

func _ordu(sah: Node3D) -> void:
	IstGeo.kaydir(Vector2.ZERO)
	var plan: Array = IstOrdugah.plan()
	var y := IstOrdugahYonetici.new()
	sah.add_child(y)
	y.set_process(false)
	y.items = plan
	for it: Dictionary in plan:
		it["y"] = IstGeo.h((it["pos"] as Vector2).x, (it["pos"] as Vector2).y)
	var adim := int(a.get("adim", "3"))
	var onb := {}
	var n := 0
	var tur := {}
	var dun := 0.0
	for i in range(0, plan.size(), adim):
		var it: Dictionary = plan[i]
		var t := Time.get_ticks_usec()
		var host := y._kur_host(i, 2)
		var t1 := Time.get_ticks_usec()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var base := Transform3D(Basis(Vector3.UP, float(it["yaw"])), Vector3(3.0, float(it["y"]), 5.0))
		ESKI_ORDU.pisir(host, base, st)
		var em := st.commit()
		var t2 := Time.get_ticks_usec()
		var kap := HIZLI.new()
		YENI_ORDU.pisir(host, base, kap, onb)
		var ym := ArrayMesh.new()
		if not kap.bos():
			ym.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, kap.diziler(false))
		var t3 := Time.get_ticks_usec()
		_say("ordu kur", t1 - t)
		_say("ordu eski", t2 - t1)
		_say("ordu yeni", t3 - t2)
		_say("ordu kose", kap.v.size())
		var k := String(it["kind"])
		var e: Array = tur.get_or_add(k, [0, 0, 0, 0])
		e[0] += 1
		e[1] += t1 - t
		e[2] += t2 - t1
		e[3] += t3 - t2
		n += 1
		if em.get_surface_count() > 0:
			var ea := em.surface_get_arrays(0)
			var ya := ym.surface_get_arrays(0)
			var ev: PackedVector3Array = ea[Mesh.ARRAY_VERTEX]
			var yv: PackedVector3Array = ya[Mesh.ARRAY_VERTEX]
			if ev.size() != yv.size():
				print("PROFIL FARK ordu %s kose %d/%d" % [it["id"], ev.size(), yv.size()])
			else:
				for q in range(0, ev.size(), maxi(1, ev.size() / 3000)):
					dun = maxf(dun, ev[q].distance_to(yv[q]) + (ea[Mesh.ARRAY_NORMAL][q] as Vector3).distance_to(ya[Mesh.ARRAY_NORMAL][q]) + absf(ea[Mesh.ARRAY_COLOR][q].r - ya[Mesh.ARRAY_COLOR][q].r) + absf(ea[Mesh.ARRAY_COLOR][q].b - ya[Mesh.ARRAY_COLOR][q].b))
		host.free()
	print("PROFIL ordu oge=%d/%d en_fark=%.6f ms_yuzey_onb=%d" % [n, plan.size(), dun, onb.size()])
	for k: String in tur:
		print("PROFIL tur %s n=%d kur=%.0f eski=%.0f yeni=%.0f ms" % [k, tur[k][0], tur[k][1] / 1000.0, tur[k][2] / 1000.0, tur[k][3] / 1000.0])
	for k: String in ist:
		print("PROFIL %-22s %.0f %s" % [k, ist[k] / (1.0 if k.ends_with("kose") else 1000.0), "" if k.ends_with("kose") else "ms"])


const ESKI_ORDU := preload("res://tests/_cevre/v2/eski_ordu.gd")
const YENI_ORDU := preload("res://tests/_cevre/v2/yeni_ordu.gd")


## Soğuk ev ağı (ilk açılış) nereye gidiyor: gövde kurma, pişirme (uzaklık ağsız), birleştirme + uzaklık ağı, sıkıştırıp yazma
func _ev() -> void:
	IstSehir.v2 = true
	for tip: String in ["sira", "dukkan", "harap", "latin", "teras", "kule"]:
		for v in [3, 11]:
			for lod in 3:
				var tmp := Node3D.new()
				var t := Time.get_ticks_usec()
				var d := IstEvler.dims(v)
				IstEvler.ev(tmp, d.x, d.z, d.y, IstEvler._tohum(v, tip), lod, tip)
				_say("ev_l%d govde" % lod, Time.get_ticks_usec() - t)
				var list := tmp.find_children("*", "MeshInstance3D", true, false)
				_say("ev_l%d parca" % lod, list.size())
				var h := Node3D.new()
				var dz: Material = World1453.srgb_mat(Dressing._material()) if lod < 2 else null
				World1453.bake(list, tmp, Transform3D.IDENTITY, h, "Isit", 0.02 if lod == 0 else 0.03, 0, lod >= 2, dz, false, false)
				t = Time.get_ticks_usec()
				var x := World1453.bake(list, tmp, Transform3D.IDENTITY, h, "Yok", 0.02 if lod == 0 else 0.03, 0, lod >= 2, dz, false, false)
				_say("ev_l%d pisir_uzaksiz" % lod, Time.get_ticks_usec() - t)
				t = Time.get_ticks_usec()
				x = World1453.bake(list, tmp, Transform3D.IDENTITY, h, "Tam", 0.02 if lod == 0 else 0.03, 0, lod >= 2, dz)
				_say("ev_l%d pisir_tam" % lod, Time.get_ticks_usec() - t)
				t = Time.get_ticks_usec()
				var k := (x.mesh as ArrayMesh).duplicate() as ArrayMesh
				ResourceSaver.save(k, "user://p7_ev.res", ResourceSaver.FLAG_COMPRESS)
				_say("ev_l%d yaz" % lod, Time.get_ticks_usec() - t)
				h.free()
				tmp.free()
	# toplu hazırlanan ve diskten okunan ağ, tek tek kurulanla aynı mı
	var an: Array = []
	for tip: String in ["sira", "dukkan", "harap", "latin", "teras", "kule"]:
		for v in [3, 11, 25, 46]:
			an.append("ev|%d|%s" % [v, tip])
	IstEvler._mesh_cache.clear()
	var kip := IstSokak.onbellek_kip
	IstSokak.onbellek_kip = "yaz"            # okuma, yaz
	var t0 := Time.get_ticks_usec()
	IstEvler.hazirla(an, [0, 1, 2])
	var t1 := Time.get_ticks_usec()
	IstSokak.onbellek_bekle()
	IstSokak.onbellek_kip = ""
	var fark := 0
	var tek := 0
	var oku := 0
	for k: String in an:
		for lod in 3:
			var q := k.split("|")
			var t := Time.get_ticks_usec()
			var tk := IstEvler._mesh_kur(int(q[1]), q[2], lod, false)
			tek += Time.get_ticks_usec() - t
			t = Time.get_ticks_usec()
			var dm := IstEvler._ob_mesh_oku(int(q[1]), q[2], lod)
			oku += Time.get_ticks_usec() - t
			var f := _fark(tk.mesh, IstEvler._mesh_cache["%s|%s|%d" % [q[1], q[2], lod]])
			var g := "disk yok" if dm == null else _fark(tk.mesh, dm)
			if f != "" or g != "":
				fark += 1
				print("PROFIL FARK EV %s l%d toplu=%s disk=%s" % [k, lod, f, g])
			tk.free()
	IstSokak.onbellek_kip = kip
	print("PROFIL ev toplu=%.0f ms tek=%.0f ms (yazma haric) okuma=%.0f ms n=%d farkli=%d" % [(t1 - t0) / 1000.0, tek / 1000.0, oku / 1000.0, an.size() * 3, fark])
	for k: String in ist:
		print("PROFIL %-22s %.0f" % [k, ist[k] / (1.0 if k.ends_with("parca") else 1000.0)])
	ist.clear()


## Desen dokusunun palete çevrilmesi: kurulumda çevrilen her doku, tek parça çevrimle (eski yol) piksel piksel aynı mı
func _doku() -> void:
	var fark := 0
	var n := 0
	var us := [0, 0]
	for d: Variant in Props._noise_cache:
		var t: Texture2D = Props._noise_cache[d] as Texture2D
		if t == null or not (t is ImageTexture) or not IstSehir.ESER._palet_tex.has(t.get_rid()):
			continue
		n += 1
		var img := t.get_image().duplicate() as Image
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		var z := Time.get_ticks_usec()
		IstSehir.ESER._tex_serit(img)
		us[0] += Time.get_ticks_usec() - z
		img.generate_mipmaps()
		var y: Texture2D = IstSehir.ESER._palet_tex[t.get_rid()]
		IstSehir.ESER._palet_tex.erase(t.get_rid())
		z = Time.get_ticks_usec()
		IstSehir.ESER._tex_of(t)
		us[1] += Time.get_ticks_usec() - z
		if img.get_data() != y.get_image().get_data():
			fark += 1
			print("PROFIL doku FARKLI %s boy=%s" % [d, img.get_size()])
	print("PROFIL doku n=%d tek=%.0f ms serit=%.0f ms farkli=%d" % [n, us[0] / 1000.0, us[1] / 1000.0, fark])


## Ordugâhın uzak ağı diskten gelince yakın katmanın ilk kurulumu uzuyor mu (uzak kurulum ortak modelleri ısıtıyordu)?
## ordusil=1: diskteki ordugâh önce silinir (uzak ağ kurulup pişirilir), yoksa diskten okunur
func _isin(sah: Node3D) -> void:
	if a.has("ordusil"):
		for f in DirAccess.get_files_at(IstSokak.ONBELLEK_DIR):
			if f.begins_with("ordu_"):
				DirAccess.remove_absolute(IstSokak.ONBELLEK_DIR + f)
	IstGeo.kaydir(Vector2.ZERO)
	var y := IstOrdugahYonetici.new()
	sah.add_child(y)
	y.set_process(false)
	y.kur(IstOrdugah.plan())
	IstSokak.onbellek_bekle()
	for lod: int in [1, 0]:
		var top := 0.0
		var l: Array = []
		for i in y.items.size():
			var t := Time.get_ticks_usec()
			y._kur_host(i, lod).queue_free()
			var ms := (Time.get_ticks_usec() - t) / 1000.0
			top += ms
			l.append([snappedf(ms, 0.1), i, y.items[i]["kind"]])
		l.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
		print("PROFIL isin lod=%d oge=%d toplam_ms=%.0f enb=%s" % [lod, l.size(), top, l.slice(0, 10)])


## Anıtların kurucuları tek tek, arka arkaya iki kez: ilk seferin fazlası bir kerelik ısınma (doku, ortak ağ), ikincisi asıl kurma
func _kur() -> void:
	var s := IstSehir.active
	var mo := {}
	var l: Array = []
	var top := [0.0, 0.0]
	for it: Dictionary in s.items:
		var mod := String(it.get("mod", ""))
		var id := String(it["id"])
		if it.has("hat") or id.begins_with("kose_") or not it.has("script") or it.has("gm") or IstBaglama.atlanabilir_mi(it):
			continue
		if mod == "v2" and not id.begins_with("mese_") and not id in ["ayasofya", "blakherna", "bozdogan", "zincir", "hub_sehir", "hub_saray", "meydan_aya_cevre"]:
			continue
		for lod: int in [1, 0]:
			var u := [0.0, 0.0, 0.0, 0.0]
			var dug := 0
			for k in 2:
				var n := Node3D.new()
				(it["holder"] as Node3D).add_child(n)
				var t := Time.get_ticks_usec()
				if it.has("make"):
					(it["make"] as Callable).call(n, lod)
				else:
					(it["script"] as GDScript).call("build_" + id, n, float(it["k"]), lod)
				u[k] = (Time.get_ticks_usec() - t) / 1000.0
				t = Time.get_ticks_usec()
				if s._paletli(it):
					IstSehir.ESER.palet(n)
				u[2 + k] = (Time.get_ticks_usec() - t) / 1000.0
				dug = n.find_children("*", "Node", true, false).size()
				n.free()
			var m: Array = mo.get_or_add("%s_l%d" % [mod, lod], [0, 0.0, 0.0, 0.0, 0.0, 0])
			m[0] += 1
			for k in 4:
				m[1 + k] += u[k]
			m[5] += dug
			top[0] += u[0] + u[2]
			top[1] += u[1] + u[3]
			l.append([snappedf(u[1] + u[3], 0.1), snappedf(u[0] + u[2], 0.1), id, lod, dug])
	print("PROFIL kur n=%d ilk=%.0f ikinci=%.0f ms" % [l.size(), top[0], top[1]])
	for k: String in mo:
		var m: Array = mo[k]
		print("PROFIL kurmod %-20s n=%d kur=%.0f/%.0f palet=%.0f/%.0f dugum=%d" % [k, m[0], m[1], m[2], m[3], m[4], m[5]])
	l.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
	for e: Array in l.slice(0, 30):
		print("PROFIL kurenb ", e)
	l.sort_custom(func(p: Array, q: Array) -> bool: return p[1] - p[0] > q[1] - q[0])
	for e: Array in l.slice(0, 15):
		print("PROFIL isinma ", e)
