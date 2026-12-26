extends "res://scripts/npc/dort_ayak.gd"
## AYAKTA KEDİ (dort_ayak.gd türü "kedi"): başı ve tekiri oturan kedinin modelinden (kedi.glb), gövdesi Blender'da; 24 kemikli.
## Yaratan: arac/kedi (govde, dik, ac, pisir, kemik); yürüyüşün Python eşi arac/kedi/poz.py, formüller aynı kalsın.
## Ayak yere basınca kaymaz: bacaklar hedefe ters kinematikle gider, adım boyu hıza göre uzar (yürüyüş → tırıs → koşu).
## Sahibi `hiz` yazar ya da `kendi_hizi` ile hız kendi yolundan ölçülür. Duruşlar 0-1 hedeftir, yumuşak geçilir.
const BOY := 0.60             # omuz yüksekliği (model birimi)
## Oturma duruşu oturan modelin (kedi.glb) başına ve ön patisine oturur (arac/kedi/oturma.py): geçişte baş zıplamaz
const OT_BAK := 0.494
const OT_BOYUN := Vector3(0, 0.045, 0.010)
const OT_BAS := Vector3(-0.014, 0.058, 0.030)
const OT_PATI := -0.070
const OT_KUYRUK := [-0.35, -0.55, -0.62, -0.62, -0.55]

var kendi_hizi := false
var comel := 0.0              # sinme
var sicra := 0.0              # atlama (havada gerilir)
var pence := 0.0              # sol ön pençe ileri
var otur := 0.0               # oturmaya iniş (oturan modele geçmeden)
var ag: MeshInstance3D
var _c := 0.0
var _s := 0.0
var _p := 0.0
var _o := 0.0
var _u := 0.0                 # hız (model birimi/sn, işaretli)
var _bx := 0.0
var _ex := 0.0
var _son := Vector3.INF
static var _kemik := {}       # ad → sıra
static var _ust := PackedInt32Array()
static var _yr := PackedVector3Array()     # kemiklerin model yeri


static func ayakta_kur(yol: String) -> bool:
	var ps := load(yol) as PackedScene
	if ps == null:
		return false
	var kok := ps.instantiate()
	var mi := _ilk_ag(kok)
	var sk := kok.find_children("*", "Skeleton3D", true, false)
	var src := mi.mesh.surface_get_material(0) as BaseMaterial3D if mi and mi.mesh else null
	if sk.is_empty() or mi.skin == null or src == null or src.albedo_texture == null:
		kok.free()
		return false
	var s := sk[0] as Skeleton3D
	_kemik.clear()
	_ust.clear()
	_yr.clear()
	for i in s.get_bone_count():
		_kemik[s.get_bone_name(i)] = i
		_ust.append(s.get_bone_parent(i))
		_yr.append(s.get_bone_global_rest(i).origin)
	_ag["kedi"] = mi.mesh
	_skin["kedi"] = mi.skin
	_doku["kedi"] = src.albedo_texture
	kok.free()
	return true


func _govde_kur(renk: Color) -> void:
	_sk = Skeleton3D.new()
	_sk.name = "HayvanIskelet"
	var ad: Array = _kemik.keys()
	for i in ad.size():
		_sk.add_bone(ad[i])
	for i in ad.size():
		var u := _ust[i]
		if u >= 0:
			_sk.set_bone_parent(i, u)
		_sk.set_bone_rest(i, Transform3D(Basis.IDENTITY, _yr[i] - (_yr[u] if u >= 0 else Vector3.ZERO)))
		_sk.set_bone_pose_position(i, _sk.get_bone_rest(i).origin)
	_sk.scale = Vector3.ONE * olcek
	add_child(_sk)
	ag = MeshInstance3D.new()
	ag.name = "Hayvan"
	ag.mesh = _ag["kedi"]
	ag.skin = _skin["kedi"]
	var kh: GDScript = load("res://scripts/npc/kucuk_hayvan.gd")      # preload döngü kurar (o da dort_ayak'ı yükler)
	ag.material_override = kh.kedi_malz(_doku["kedi"], renk)
	ag.set_meta("birlik_yok", true)
	ag.set_meta("pisen_renk", Callable(kh, "ayakta_ikiz").bind(renk))
	ag.custom_aabb = AABB(Vector3(-0.5, -0.15, -1.2), Vector3(1.0, 1.3, 2.0))
	_sk.add_child(ag)
	ag.skeleton = NodePath("..")
	_t = randf() * 20.0
	_evre = randf()


## Oturma duruşu tamam mı (oturan modele geçilebilir)
func oturdu() -> bool:
	return _o >= 1.0


## Oturan modelden kalkış: duruş hemen kurulur, ilk karede ayakta görünmesin
func kalkmaya_basla() -> void:
	_o = 1.0
	otur = 0.0
	_c = 0.0
	_s = 0.0
	_p = 0.0
	_poz(0.0)


func _bas_no() -> int:
	return _kemik["bas"]


func ayak_z() -> Vector2:
	return Vector2(0.20, -0.31) * olcek


static func _sm(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


## Düzlemde iki kemik (y,z): a→b→c dinlenme yeri, h hedef; iki kemiğin mutlak dönüşü (x ekseninde)
static func _iki(a: Vector2, b: Vector2, c: Vector2, h: Vector2) -> Vector2:
	var l1 := a.distance_to(b)
	var l2 := b.distance_to(c)
	var d := h - a
	var r := clampf(d.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.998)
	var y := 1.0 if (b - a).cross(c - a) < 0.0 else -1.0
	var a1 := d.angle() + y * acos(clampf((l1 * l1 + r * r - l2 * l2) / (2.0 * l1 * r), -1.0, 1.0))
	var b2 := a + Vector2.from_angle(a1) * l1
	var h2 := a + d.normalized() * r
	return Vector2(a1 - (b - a).angle(), (h2 - b2).angle() - (c - b).angle())


## Bacağın evresi 0-1 → (ileri −1…1, kalkış, bilek bükülmesi, itiş)
static func _adim(e: float, basma: float) -> Vector4:
	if e < basma:
		var t := e / basma
		return Vector4(1.0 - 2.0 * t, 0.0, 0.0, smoothstep(0.68, 1.0, t))
	var t := (e - basma) / (1.0 - basma)
	return Vector4(-1.0 + 2.0 * smoothstep(0.0, 1.0, t), sin(PI * t), sin(PI * minf(t * 1.25, 1.0)), 1.0 - smoothstep(0.0, 0.45, t))


func _don_yaz(ad: String, b: Basis) -> void:
	_sk.set_bone_pose_rotation(_kemik[ad], b.get_rotation_quaternion())


static func _x(a: float) -> Basis:
	return Basis(Vector3.RIGHT, a)


static func _y(a: float) -> Basis:
	return Basis(Vector3.UP, a)


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	if kendi_hizi:
		var yer := global_position
		if _son.is_finite():
			var d := yer - _son
			var on := global_basis.z
			var v := Vector2(d.x, d.z).length() / delta
			if v < 9.0:
				hiz = lerpf(hiz, v * (-1.0 if d.x * on.x + d.z * on.z < -0.3 * d.length() * on.length() else 1.0), clampf(delta * 14.0, 0.0, 1.0))
		_son = yer
	if not is_visible_in_tree():
		return
	_t += delta
	_c = lerpf(_c, comel, clampf(delta * 11.0, 0.0, 1.0))
	_s = move_toward(_s, sicra, delta * 9.0)
	_p = move_toward(_p, pence, delta * 10.0)
	_o = move_toward(_o, otur, delta * 4.5)
	_u = lerpf(_u, hiz / olcek, clampf(delta * 12.0, 0.0, 1.0))
	_poz(delta)


func _poz(delta: float) -> void:
	var h := absf(_u)
	var g := _sm(0.0, 0.5, h)
	var kos := _sm(1.4, 4.2, h)
	var S := lerpf(0.72, 2.3, clampf((h - 0.6) / 4.2, 0.0, 1.0))
	var basma := clampf(0.52 / S, 0.26, 0.66)
	var boy := S * basma * 0.5
	_evre = fposmod(_evre + _u * delta / S, 1.0)
	var w := _evre * TAU
	var dur := (1.0 - g) * (1.0 - _c) * (1.0 - _s)
	# Dururken çevresine bakar, ara sıra başını eğip koklar
	_bx = lerpf(_bx, clampf(bak, -1.1, 1.1) + dur * (sin(_t * 0.43) * 0.30 + sin(_t * 1.07) * 0.10) * (1.0 if absf(bak) < 0.02 else 0.25), clampf(delta * 7.0, 0.0, 1.0))
	_ex = lerpf(_ex, clampf(egil, -0.7, 0.7), clampf(delta * 7.0, 0.0, 1.0))
	var al := -0.010 * g * (1.0 - cos(2.0 * w)) * 0.5 - 0.022 * kos * g - 0.185 * _c - 0.02 * _s + 0.004 * sin(_t * 1.9) * (1.0 - g)
	var bel_p := _yr[0] + Vector3(0.012 * g * (1.0 - kos) * sin(w), al - 0.150 * _o, -0.035 * _o)
	var egim := 0.035 * g * sin(2.0 * w) * kos * 2.2 + 0.10 * _c - 0.20 * _s
	var yan := 0.05 * g * (1.0 - kos) * sin(w)
	var bel_r := _x(egim - 0.56 * _o)
	var gog_r := _y(yan) * _x(-0.10 * kos * g * sin(2.0 * w + 0.6) + 0.02 * _c - 0.12 * _o)
	# Sinerken sağrı kıpırdar (atlamadan önce)
	var kal_r := _y(-yan + _c * 0.05 * sin(_t * 11.0)) * Basis(Vector3.BACK, 0.05 * g * (1.0 - kos) * sin(w)) * _x(0.12 * kos * g * sin(2.0 * w + 0.6) - 0.10 * _c - 0.38 * _o)
	_sk.set_bone_pose_position(0, bel_p)
	_don_yaz("bel", bel_r)
	_don_yaz("gogus", gog_r)
	_don_yaz("kalca", kal_r)
	var ge := egim - 0.68 * _o
	var bi := 0.42 * g * (1.0 - _c) * lerpf(0.55, 1.0, kos) + 0.75 * _c + 0.35 * _s
	var bx := _bx * (1.0 - _o)
	var boy_r := _y(bx * 0.45) * _x(bi - ge * 0.6 + _ex * 0.35)
	var bas_r := _y(bx * 0.55) * _x(-bi * 0.92 - ge * 0.4 + _ex * 0.65 + 0.03 * g * sin(2.0 * w + 1.0))
	if _o > 0.0:
		bas_r = bas_r.slerp((bel_r * gog_r * boy_r).inverse() * _y(OT_BAK), _o)
	_don_yaz("boyun", boy_r)
	_don_yaz("bas", bas_r)
	var ib: int = _kemik["boyun"]
	var ik: int = _kemik["bas"]
	_sk.set_bone_pose_position(ib, _yr[ib] - _yr[_ust[ib]] + OT_BOYUN * _o)
	_sk.set_bone_pose_position(ik, _yr[ik] - _yr[_ust[ik]] + OT_BAS * _o)
	var kuy := lerpf(0.25, -0.20, g) * (1.0 - _c) * (1.0 - _s) * (1.0 - _o) - 0.35 * _c - 0.30 * _s + 1.10 * _o
	for i in 5:
		var y := sin(_t * 1.7 - i * 0.75) * (0.10 + 0.05 * i) * (1.0 - 0.4 * g) + g * 0.10 * sin(w - i * 0.8) + _c * sin(_t * 9.0 - i * 0.9) * 0.05 * i
		y = lerpf(y, OT_KUYRUK[i], _o)
		_don_yaz("kuy%d" % (i + 1), _y(y) * _x((kuy if i == 0 else -0.10 * g * (1.0 if i < 3 else -1.0)) + (-0.12 * _c if i in [1, 2] else 0.0) - (0.16 * _o if i == 1 else 0.0)))
	var bel := Transform3D(bel_r, bel_p)
	var gog := bel * Transform3D(gog_r, _yr[_kemik["gogus"]] - _yr[0])
	var kal := bel * Transform3D(kal_r, _yr[_kemik["kalca"]] - _yr[0])
	var capraz := _sm(1.2, 2.4, h)
	# Yürüyüş: sol arka, sol ön, sağ arka, sağ ön sırayla; tırısta çaprazlar birlikte
	_bacak("l", true, fposmod(_evre + lerpf(0.25, 0.5, capraz), 1.0), gog, basma, boy, g, kos)
	_bacak("l", false, _evre, kal, basma, boy, g, kos)
	_bacak("r", true, fposmod(_evre + lerpf(0.75, 1.0, capraz), 1.0), gog, basma, boy, g, kos)
	_bacak("r", false, fposmod(_evre + 0.5, 1.0), kal, basma, boy, g, kos)


func _bacak(t: String, on: bool, e: float, us: Transform3D, basma: float, boy: float, g: float, kos: float) -> void:
	var u: int = _kemik[("on_ust_" if on else "ar_ust_") + t]
	var a: int = _kemik[("on_alt_" if on else "ar_alt_") + t]
	var b: int = _kemik[("on_pati_" if on else "ar_tarak_") + t]
	var ad := _adim(e, basma)
	var hd: Vector3
	var aci: float
	if on:
		aci = (1.15 * ad.z + 0.55 * ad.w * (1.0 - ad.y)) * g
		hd = _yr[b] + Vector3(0, (lerpf(0.055, 0.12, kos) * ad.y + 0.022 * ad.w) * g, (boy * ad.x + 0.02 * ad.w) * g + 0.03 * _c + OT_PATI * _o)
		if _s > 0.0:
			hd = hd.lerp(_yr[b] + Vector3(0, 0.10, 0.20), _s)
			aci = lerpf(aci, -0.25, _s)
		if _p > 0.0 and t == "l":
			hd = hd.lerp(Vector3(_yr[b].x * 0.6, 0.40, 0.40), _p)
			aci = lerpf(aci, -0.9, _p)
	else:
		aci = lerpf((-0.12 * ad.x + 0.62 * ad.w + 0.50 * ad.z) * g, 0.75, _s) - 0.28 * _c - 1.15 * _o
		var pt := _yr[_kemik["ar_pati_" + t]]
		var yer := pt + Vector3(0, (lerpf(0.045, 0.11, kos) * ad.y + 0.028 * ad.w) * g, boy * ad.x * g)
		yer = yer.lerp(pt + Vector3(0, 0.02, -0.22), _s) + Vector3(0, 0, 0.10 * _o)
		hd = yer + _x(aci) * (_yr[b] - pt)
	var y := us.affine_inverse() * hd
	var ko := _yr[_ust[u]]
	var p0 := _yr[u] - ko
	var p1 := _yr[a] - ko
	var p2 := _yr[b] - ko
	var r := _iki(Vector2(p0.y, p0.z), Vector2(p1.y, p1.z), Vector2(p2.y, p2.z), Vector2(y.y, y.z))
	var ust := atan2(us.basis.y.z, us.basis.y.y)
	_sk.set_bone_pose_rotation(u, Quaternion(Vector3.RIGHT, r.x))
	_sk.set_bone_pose_rotation(a, Quaternion(Vector3.RIGHT, r.y - r.x))
	_sk.set_bone_pose_rotation(b, Quaternion(Vector3.RIGHT, aci - r.y - ust))
	if not on:
		_sk.set_bone_pose_rotation(_kemik["ar_pati_" + t], Quaternion(Vector3.RIGHT, -aci + (0.55 * ad.z + 0.35 * ad.w * (1.0 - ad.y)) * g + 0.5 * _s))
