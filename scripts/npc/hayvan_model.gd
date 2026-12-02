class_name HayvanModel
extends Node3D
## G30: hayvanların gerçek (Tripo, iskeletli) modeli. Ortak katman: tür → model, gerçek ölçek, yön, yürüme, durma pozu.
##
## - Model: assets/models/g/hayvan/<ad>.glb (katalog kategori "hayvan"). İskeletli + `preset:quadruped:walk` (11 model);
##   kedi ve tavuk iskeletsiz: KARAR 2 gereği prosedürel kalır (bu katman onları kurmaz).
## - Ölçek: çağrı yerindeki etkin H (cidago = omuz yüksekliği, CanliKit.tanim "H"si ya da çağıranın ezdiği değer) modelin
##   ön bacak üstündeki sırt yüksekliğinden ölçülür (bağ pozu; OLC). Aynı tür aynı boyda: eyer, araba oku, ağıl ölçüleri.
## - Yön: +Z ileri (Person gibi). Modelin başı −Z'deyse 180° döner.
## - Yürüme: animasyon hızı ayak kaymasız: duruş evresindeki ayağın gövdeye göre geri kayma hızı (model birimi/sn) ×
##   ölçek = yürüme hızı → speed_scale = hız / (kayma × ölçek).
## - Durma: yürüme döngüsünün dört ayak yerde karesi (en yüksek ayağın en alçak olduğu kare); üstüne kemiklere küçük ek
##   dönüş: soluma (sırt), kuyruk, baş (otla / böğür). Yürümeden durmaya geçiş adımı tamamlar (poz sıçraması yok).
## - Yatma: bacak zincirleri katlanır, gövde iner (Ox.lie).
## - Don: model dokusu çağrının rengine boyanır (KARAR 3: albedo çarpanı = renk / dokunun post rengi; desen kalır).
## - Bayrak: HAYVAN=0 ya da --hayvan=0 → kapalı (prosedürel canli_kit). GMODEL=0 da kapatır. GDERI etkilemez.
## Belge: docs/_kanit_hayvan30/rapor.md

const DIZIN := "res://assets/models/g/hayvan/%s.glb"
## tür → model adı
const MODEL := {"at": "at_sipahi", "at_sultan": "at_sultan", "at_yuk": "at_yuk", "okuz": "okuz", "manda": "manda",
	"deve": "deve", "katir": "katir", "esek": "esek", "keci": "keci", "koyun": "koyun", "kopek": "kopek"}
## Modele geçen türler (git/kal tablosu, rapor §2). Burada olmayan tür prosedürel kalır.
const GIT := ["at", "at_sultan", "at_yuk", "okuz"]
## Boyanmayan modeller (KARAR 3: Sultan'ın atı kendi dokusuyla)
const BOYASIZ := ["at_sultan"]

static var _acik := -1
static var _olc := {}            # model adı → ölçüm sözlüğü (OLC)
static var _malz := {}           # "ad|renk|ölçek|gece" → Material


## Bayrak (bir kez): HAYVAN=0 / --hayvan=0 kapatır; GMODEL=0 da kapatır
static func acik() -> bool:
	if _acik < 0:
		_acik = 1
		if OS.get_environment("HAYVAN") == "0":
			_acik = 0
		for a: String in OS.get_cmdline_user_args() + OS.get_cmdline_args():
			if a == "--hayvan=0":
				_acik = 0
			elif a == "--hayvan=1":
				_acik = 1
		print("HAYVAN bayrak acik=%d" % _acik)
	return _acik == 1 and GModel.acik()


## Tür modele geçti mi (bayrak açık, tür GIT'te, model dosyası var)
static func var_mi(tur: String) -> bool:
	return acik() and tur in GIT and MODEL.has(tur) and ResourceLoader.exists(DIZIN % MODEL[tur])


## Yeni model düğümü. H: cidago (m). opt: renk (Color; boyanır), poz ("dur" | "otla" | "yat").
static func yeni(tur: String, H: float, opt := {}) -> HayvanModel:
	var m := HayvanModel.new()
	m.tur = tur
	m.ad = MODEL.get(tur, tur)
	m.H = H
	m.renk = opt.get("renk", null)
	m.name = "HayvanModel_%s" % tur
	var pz := String(opt.get("poz", "dur"))
	m.otla = 1.0 if pz == "otla" else 0.0
	m.yat = pz == "yat"
	m._kur()
	return m


var tur := ""
var ad := ""
var H := 1.0
var renk = null                  # Color ya da null (boyasız)
## Yürüme hızı (m/sn); 0: durur (adımı tamamlayıp dört ayak yerde)
var hiz := 0.0
## 0..1: baş otlamaya iner
var otla := 0.0
## 0..1: baş kalkar (böğürme, kişneme)
var bas_kalk := 0.0
## Yatma (bacaklar katlanır, gövde iner)
var yat := false
## Bakış: başın yana dönüşü (radyan)
var bas_yaw := 0.0

var olcek := 1.0
var model: Node3D
var skel: Skeleton3D
var ap: AnimationPlayer
var _anim := ""
var _t := 0.0
var _yuruyor := false
var _yat_k := 0.0
var _otla_k := 0.0
var _kalk_k := 0.0
var _taban := {}                 # kemik → Quaternion (animasyonun verdiği poz; ek dönüşler bunun üstüne)
var _taban_poz := {}             # kemik → Vector3 (kök kemiğinin yeri)
var O: Dictionary                # ölçüm


func _kur() -> void:
	var ps := load(DIZIN % ad) as PackedScene
	model = ps.instantiate() as Node3D
	model.name = "Model"
	O = olcum(ad, model)
	olcek = H / maxf(float(O["cidago"]), 0.01)
	model.scale = Vector3.ONE * olcek
	if float(O["ileri"]) < 0.0:
		model.rotation.y = PI
	add_child(model)
	skel = _ilk(model, "Skeleton3D") as Skeleton3D
	ap = _ilk(model, "AnimationPlayer") as AnimationPlayer
	model.add_to_group("hayvanlar")      # zemin denetimi (testte)
	_malzeme()
	if ap:
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		_anim = String(O["anim"])
		ap.play(_anim)
		ap.seek(float(O["dur_t"]), true)
		_taban_al()


static func _ilk(n: Node, cls: String) -> Node:
	var l := n.find_children("*", cls, true, false)
	return l[0] if not l.is_empty() else null


## Eyer üstü (binicinin oturduğu nokta) host yerelinde: sırtın en yüksek noktası, cidago ile sağrı arasının ortası
func eyer_y() -> float:
	return float(O.get("eyer", O["cidago"])) * olcek


## Ön ve arka ayak çiftinin host yerelindeki z'si (AyakHayvan)
func ayak_z() -> Vector2:
	var f: float = float(O["on_z"]) * olcek * signf(float(O["ileri"]))
	var r: float = float(O["arka_z"]) * olcek * signf(float(O["ileri"]))
	return Vector2(f, r)


# ================================================================ ölçüm (model başına bir kez)

## OLC: {ileri: ±1 (başın z işareti), cidago (model birimi), eyer, on_z, arka_z, anim, uzunluk, kayma (model br/sn),
## dur_t (dört ayak yerde karesi), ayak: [kemik dizinleri], bas, boyun, kuyruk, sirt: [kemik], bacak: {zincir: [kemikler]}}
static func olcum(p_ad: String, inst: Node3D = null) -> Dictionary:
	if _olc.has(p_ad):
		return _olc[p_ad]
	var kendi := inst == null
	if kendi:
		inst = (load(DIZIN % p_ad) as PackedScene).instantiate() as Node3D
	var sk := _ilk(inst, "Skeleton3D") as Skeleton3D
	var a := _ilk(inst, "AnimationPlayer") as AnimationPlayer
	var o := {"ileri": 1.0, "cidago": 1.0, "on_z": 0.3, "arka_z": -0.3, "anim": "", "uzunluk": 1.0, "kayma": 0.3, "dur_t": 0.0}
	if sk == null:
		_olc[p_ad] = o
		if kendi:
			inst.free()
		return o
	# zincirler
	var zin := {}
	for i in sk.get_bone_count():
		var k := sk.get_bone_name(i).trim_prefix("tripo::")
		var z := k.rstrip("0123456789").trim_suffix("_")
		if not zin.has(z):
			zin[z] = []
		(zin[z] as Array).append(i)
	var bas_z := 0.0
	if zin.has("Head"):
		bas_z = sk.get_bone_global_rest((zin["Head"] as Array)[-1]).origin.z
	o["ileri"] = 1.0 if bas_z >= 0.0 else -1.0
	var ileri: float = o["ileri"]
	# bacak zincirleri: ön çift başın tarafında
	var on: Array = []
	var arka: Array = []
	var bacak := {}
	for z: String in zin:
		if z.contains("Limb"):
			bacak[z] = zin[z]
			var r0 := sk.get_bone_global_rest((zin[z] as Array)[0]).origin
			(on if r0.z * ileri > 0.0 else arka).append(z)
	o["bacak"] = bacak
	o["on"] = on
	o["arka"] = arka
	var oz := 0.0
	for z: String in on:
		oz += sk.get_bone_global_rest((bacak[z] as Array)[0]).origin.z
	var az := 0.0
	for z: String in arka:
		az += sk.get_bone_global_rest((bacak[z] as Array)[0]).origin.z
	o["on_z"] = oz / maxf(on.size(), 1)
	o["arka_z"] = az / maxf(arka.size(), 1)
	o["bas"] = zin.get("Head", [])
	o["sirt"] = zin.get("Spine", [])
	o["kuyruk"] = zin.get("Tail", [])
	# cidago ve eyer: bağ pozu köşeleri (iskelet uzayı), baş zinciri dışındaki kemiklere bağlı olanlar
	var bas_set := {}
	for b: int in o["bas"]:
		bas_set[b] = true
	var cid := 0.0
	var eyer := 0.0
	var oz_: float = o["on_z"]
	var az_: float = o["arka_z"]
	var L := absf(oz_ - az_)
	for c in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null:
			continue
		var skin := mi.skin
		var bind_bone: Array = []
		for b in skin.get_bind_count():
			var bi := skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(skin.get_bind_name(b))
			bind_bone.append(bi)
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var bpv := bo.size() / maxi(v.size(), 1)
			for k in v.size():
				var p := v[k]
				# en ağır kemik
				var bw := -1.0
				var bb := 0
				for j in bpv:
					if we[k * bpv + j] > bw:
						bw = we[k * bpv + j]
						bb = bo[k * bpv + j]
				var kem: int = bind_bone[bb] if bb < bind_bone.size() else -1
				if bas_set.has(kem):
					continue
				if absf(p.z - oz_) < L * 0.06:
					cid = maxf(cid, p.y)
				if absf(p.z - lerpf(oz_, az_, 0.35)) < L * 0.06 and absf(p.x) < 0.08:
					eyer = maxf(eyer, p.y)
	o["cidago"] = cid if cid > 0.0 else 1.0
	o["eyer"] = eyer if eyer > 0.0 else o["cidago"]
	# yürüme: kayma hızı ve dört ayak yerde karesi
	if a and a.get_animation_list().size() > 0:
		var an_ad: String = a.get_animation_list()[0]
		var an := a.get_animation(an_ad)
		o["anim"] = an_ad
		o["uzunluk"] = an.length
		var ayaklar: Array = []
		for z: String in bacak:
			ayaklar.append((bacak[z] as Array)[-1])
		o["ayak"] = ayaklar
		var N := 48
		var iz: Array = []
		for f in N + 1:
			a.play(an_ad)
			a.seek(an.length * f / N, true)
			var satir: Array = []
			for b: int in ayaklar:
				satir.append(sk.get_bone_global_pose(b).origin)
			iz.append(satir)
		var miny: Array = []
		var maxy: Array = []
		for j in ayaklar.size():
			var lo := INF
			var hi := -INF
			for f in N + 1:
				lo = minf(lo, (iz[f][j] as Vector3).y)
				hi = maxf(hi, (iz[f][j] as Vector3).y)
			miny.append(lo)
			maxy.append(hi)
		# kayma: duruştaki ayağın z hızı (ileri yönün tersine), bütün ayakların ortalaması
		var top := 0.0
		var say := 0.0
		for j in ayaklar.size():
			var lim: float = miny[j] + (maxy[j] - miny[j]) * 0.15
			for f in N:
				var p0: Vector3 = iz[f][j]
				var p1: Vector3 = iz[f + 1][j]
				if p0.y <= lim and p1.y <= lim:
					top += -(p1.z - p0.z) * ileri / (an.length / N)
					say += 1.0
		o["kayma"] = maxf(top / maxf(say, 1.0), 0.02)
		# dört ayak yerde: kalkık ayakların en yükseğinin en alçak olduğu kare
		var best := INF
		var bt := 0.0
		for f in N:
			var en := 0.0
			for j in ayaklar.size():
				en = maxf(en, (iz[f][j] as Vector3).y - float(miny[j]))
			if en < best:
				best = en
				bt = an.length * f / N
		o["dur_t"] = bt
		o["dur_kalkik"] = best
		a.stop()
	print("HAYVANOLC %s ileri=%+d cidago=%.3f eyer=%.3f on_z=%.3f arka_z=%.3f kayma=%.3f anim=%.2f dur_t=%.2f" % [p_ad, int(o["ileri"]),
		o["cidago"], o["eyer"], o["on_z"], o["arka_z"], o["kayma"], o["uzunluk"], o["dur_t"]])
	_olc[p_ad] = o
	if kendi:
		inst.free()
	return o


# ================================================================ malzeme

## Toon + kenar ışığı + ölçekli dış hat (GDeri malzemesi gibi); dokunun post rengine göre boyanır
func _malzeme() -> void:
	var boya: Color = Color.WHITE
	if renk is Color and not (tur in BOYASIZ):
		boya = boya_carpani(ad, renk)
	var key := "%s|%s|%d|%s" % [ad, boya.to_html(), roundi(olcek * 20.0), Props.outlines]
	for c in model.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		mi.set_meta("birlik_yok", true)       # GorselDil dokunmaz (GDeri gibi; malzeme burada kurulur)
		mi.set_meta("hayvan_model", ad)
		for si in mi.mesh.get_surface_count():
			var k := "%s|%s|%d" % [key, mi.name, si]
			var m: Material = _malz.get(k)
			if m == null:
				var src := mi.get_active_material(si) as BaseMaterial3D
				var mm: BaseMaterial3D = src.duplicate() if src else StandardMaterial3D.new()
				mm.albedo_color = boya
				mm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
				mm.specular_mode = BaseMaterial3D.SPECULAR_TOON
				mm.roughness = 0.9
				mm.metallic = 0.0
				mm.cull_mode = BaseMaterial3D.CULL_BACK
				mm.rim_enabled = true
				mm.rim = 0.18
				mm.rim_tint = 0.5
				if Props.outlines:
					var o := StandardMaterial3D.new()
					o.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					o.albedo_color = Props.OUTLINE_COLOR
					o.cull_mode = BaseMaterial3D.CULL_FRONT
					o.grow = true
					o.grow_amount = Props.OUTLINE_WIDTH / maxf(olcek, 0.01)
					o.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
					mm.next_pass = o
				m = mm
				_malz[k] = m
			mi.set_surface_override_material(si, m)


static var _post := {}

## Dokunun post rengi (ortanca parlaklıktaki piksellerin ortalaması; eyer/örtü gibi doygun renkler az ağırlıkta)
static func post_rengi(p_ad: String) -> Color:
	if _post.has(p_ad):
		return _post[p_ad]
	var c := Color(0.5, 0.5, 0.5)
	var inst := (load(DIZIN % p_ad) as PackedScene).instantiate() as Node3D
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mat := (n as MeshInstance3D).get_active_material(0) as BaseMaterial3D
		if mat and mat.albedo_texture:
			var im := mat.albedo_texture.get_image()
			if im:
				im = im.duplicate()
				if im.is_compressed():
					im.decompress()
				im.resize(64, 64, Image.INTERPOLATE_BILINEAR)
				var s := Vector3.ZERO
				var w := 0.0
				for y in 64:
					for x in 64:
						var px := im.get_pixel(x, y)
						var sat := px.s
						var ww := 1.0 - clampf(sat * 1.5 - 0.3, 0.0, 0.9)
						s += Vector3(px.r, px.g, px.b) * ww
						w += ww
				s /= maxf(w, 0.001)
				c = Color(s.x, s.y, s.z)
			break
	inst.free()
	_post[p_ad] = c
	return c


## Boyama çarpanı: istenen renk / dokunun post rengi (kanal başına 0,2..2,0)
static func boya_carpani(p_ad: String, r: Color) -> Color:
	var p := post_rengi(p_ad)
	return Color(clampf(r.r / maxf(p.r, 0.02), 0.2, 2.0), clampf(r.g / maxf(p.g, 0.02), 0.2, 2.0), clampf(r.b / maxf(p.b, 0.02), 0.2, 2.0))


# ================================================================ canlandırma

func _taban_al() -> void:
	_taban.clear()
	for b: int in _ek_kemikler():
		_taban[b] = skel.get_bone_pose_rotation(b)
	if skel.get_bone_count() > 0:
		_taban_poz[0] = skel.get_bone_pose_position(0)


func _ek_kemikler() -> Array:
	var l: Array = []
	l.append_array(O.get("sirt", []))
	l.append_array(O.get("bas", []))
	l.append_array(O.get("kuyruk", []))
	for z: String in O.get("bacak", {}):
		l.append_array(O["bacak"][z])
	return l


func _process(delta: float) -> void:
	if ap == null or skel == null:
		return
	_t += delta
	var kayma: float = float(O["kayma"]) * olcek
	var dur_t: float = O["dur_t"]
	var uz: float = O["uzunluk"]
	if hiz > 0.05 and not yat:
		_yuruyor = true
		ap.advance(delta * clampf(hiz / maxf(kayma, 0.01), 0.1, 4.0))
		_taban_al()
	elif _yuruyor:
		# adımı tamamla: dört ayak yerde karesine gelince dur
		var once := ap.current_animation_position
		ap.advance(delta * 0.9)
		var simdi := ap.current_animation_position
		var gecti := (once <= dur_t and simdi >= dur_t) or (simdi < once and (dur_t >= once or dur_t <= simdi))
		if gecti or absf(simdi - dur_t) < 0.02:
			ap.seek(dur_t, true)
			_yuruyor = false
		_taban_al()
	# ek dönüşler (taban pozun üstüne)
	var k := clampf(delta * 3.0, 0.0, 1.0)
	_yat_k = lerpf(_yat_k, 1.0 if yat else 0.0, clampf(delta * 1.5, 0.0, 1.0))
	_otla_k = lerpf(_otla_k, otla, k)
	_kalk_k = lerpf(_kalk_k, bas_kalk, clampf(delta * 5.0, 0.0, 1.0))
	var yan := (skel.global_basis.inverse() * global_basis.x).normalized()
	var dik := (skel.global_basis.inverse() * global_basis.y).normalized()
	if yan.length_squared() < 0.5:
		yan = Vector3.RIGHT
		dik = Vector3.UP
	var ileri: float = O["ileri"]
	var hareket := 1.0 if _yuruyor else 0.0
	for b: int in _taban:
		skel.set_bone_pose_rotation(b, _taban[b])
	if _taban_poz.has(0):
		skel.set_bone_pose_position(0, _taban_poz[0])
	# soluma: sırtın ortası hafif kalkar
	var sirt: Array = O.get("sirt", [])
	if sirt.size() > 2:
		_don(sirt[sirt.size() / 2], yan, sin(_t * 1.7) * 0.012 * (1.0 - hareket))
	# baş: otla (iner), kalk (kalkar), yana bakış
	var bas: Array = O.get("bas", [])
	if bas.size() > 0:
		var asagi := (_otla_k * 0.9 - _kalk_k * 0.45 + sin(_t * 0.6) * 0.03 * (1.0 - hareket)) * ileri
		_don(bas[0], yan, asagi * 0.6)
		if bas.size() > 1:
			_don(bas[1], yan, asagi * 0.4)
		_don(bas[0], dik, bas_yaw)
	# kuyruk: sinek kovar
	var kuy: Array = O.get("kuyruk", [])
	if kuy.size() > 0:
		_don(kuy[0], dik, sin(_t * 1.3) * 0.25)
		if kuy.size() > 1:
			_don(kuy[1], dik, sin(_t * 1.3 - 0.6) * 0.18)
	if _yat_k > 0.01:
		_yat_poz(yan, ileri)


## Kemiği iskelet uzayındaki eksen etrafında döndürür (pivotu kemiğin başı): yerel = P⁻¹ · R · P · yerel
func _don(b: int, eksen: Vector3, aci: float) -> void:
	if absf(aci) < 1e-5:
		return
	var par := skel.get_bone_parent(b)
	var P := skel.get_bone_global_pose(par).basis.get_rotation_quaternion() if par >= 0 else Quaternion.IDENTITY
	var R := Quaternion(eksen, aci)
	var q := P.inverse() * R * P * skel.get_bone_pose_rotation(b)
	skel.set_bone_pose_rotation(b, q.normalized())


## Yatma: ön bacaklar dirsekten öne-alta katlanır, arka bacaklar gövdenin altına; gövde (kök kemiği) iner
func _yat_poz(yan: Vector3, ileri: float) -> void:
	var y := _yat_k
	var bacak: Dictionary = O.get("bacak", {})
	for z: String in bacak:
		var ch: Array = bacak[z]
		var onde: bool = z in (O.get("on", []) as Array)
		if ch.size() < 3:
			continue
		var s := ileri * (1.0 if onde else -1.0)
		_don(ch[0], yan, -0.35 * y * s * (1.0 if onde else 1.0))
		_don(ch[1], yan, 1.5 * y * s)
		_don(ch[2], yan, -2.2 * y * s)
	# kök kemiği iskelet uzayında (model birimi): cidagonun %42'si iner
	var drop := float(O["cidago"]) * 0.42 * y
	if _taban_poz.has(0):
		var dik := (skel.global_basis.orthonormalized().inverse() * global_basis.orthonormalized().y).normalized()
		skel.set_bone_pose_position(0, (_taban_poz[0] as Vector3) - dik * drop)
