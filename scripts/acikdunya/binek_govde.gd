extends Node3D
## AÇIK DÜNYA, at yapı taşının GÖRÜNEN yarısı (binek.gd kurar): eyerdeki Tolga'nın gövdesi (başı yok: kamera başın
## yerinde), bütün gövdenin gölgesi, dizgini tutan iki el (HandRig) ve gemden ellere giden deri dizgin; bağlama ipi.
## Gövde bir kez kişi modelinden (Player._me_person, "ride" duruşu) alınır, sonra donuktur: kare başına yalnız bu düğümün
## yeri (eyer kemiği) ve dizginin uçları yazılır. Arayüz: kur(at, oyuncu), binili(b), yenile(delta, durum), bagla(halka).

const EL_ARA := 0.105         # dizgini tutan iki yumruğun orta hattan uzaklığı (m)
const EL_ASAGI := 0.37        # gözden bu kadar aşağıda
const EL_ILERI := 0.50        # gözden bu kadar ileride
const YUMRUK := 0.025         # yumruğun ortasından, kayışın yumruğun içinde bittiği yere (m)

var at: Horse
var pl: Player
## Göz ve oturma yeri, atın dinlenme yerelinde (eyer kemiğiyle birlikte gezer)
var goz := Vector3(0.0, 2.34, 0.06)
var oturma := Vector3(0.0, 1.43, 0.05)

var _govde: Node3D            # görünen (başsız) gövde
var _golge: Node3D            # yalnız gölge atan bütün gövde
var _el: Array = []           # [sol HandRig, sağ HandRig]
var _el_kok: Array = []       # ellerin tutunduğu düğümler (dizgin çekilince geri gelir)
var _yum: Array = [Vector3.ZERO, Vector3.ZERO]      # yumruk ortası (düğüm yereli, dinlenme)
var _bas_yon: Array = [Vector3.UP, Vector3.UP]      # başparmak yönü
var _kayis: Array = []        # [sol dizgin, sağ dizgin, iki el arası, bağlama ipi]
var _ek1: Array = [Vector3.ZERO, Vector3.ZERO]      # boynun yanından geçiren ara noktaların farkı
var _ek2: Array = [Vector3.ZERO, Vector3.ZERO]
var _ek1b: Array = [Vector3.ZERO, Vector3.ZERO]     # dışarıdan bakılırken (bütün gövdenin yumruklarından)
var _ek2b: Array = [Vector3.ZERO, Vector3.ZERO]
var _binili := false
var _halka := Vector3.INF     # bağlama halkası (dünya)
var _cek := 0.0               # dizgin çekişi (0 gevşek, 1 fren)
var _uzan := 0.0              # ellerin öne uzanması (dörtnal, atlama)
var _don := 0.0
var _dis := false             # kamera oyuncunun gözü değil (fotoğraf, ara sahne): başlı bütün gövde görünür
var _el_dis: Array = [Vector3.ZERO, Vector3.ZERO]      # bütün gövdenin yumrukları
var _model := ""
static var _sablon := {}      # model adı → [gövde, gölge, göz]: ikinci at ve yeniden biniş yeniden kurmaz
static var _tup: ArrayMesh
static var _golgelendirici: Shader


func kur(p_at: Horse, p_pl: Player) -> void:
	at = p_at
	pl = p_pl
	name = "BiniciGovdesi"
	oturma = Vector3(0, at.eyer, at.eyer_z)
	for i in 4:
		_kayis.append(_kayis_kur())
	_govde_kur()
	_ara_noktalar()
	binili(false)


## Kıyafet değiştiyse (fes, kaftan) gövde ve kollar yenilenir; binişte çağrılır
func tazele() -> void:
	if pl != null and pl._me_model() + pl._kol_adi() != _model:
		_govde_kur()
		_ara_noktalar()


func binili(b: bool) -> void:
	_binili = b
	if is_instance_valid(_govde):
		_govde.visible = b
	if is_instance_valid(_golge):
		_golge.visible = b
	for e: Node3D in _el_kok:
		e.visible = b
	# Binici yokken atın kendi (modeldeki) dizgini yeter: elden çıkan kayışlar gizli
	for i in 3:
		(_kayis[i] as Node3D).visible = b
	_dis = false
	_golge_kip(false)


## Başka bir kameradan bakılıyorsa (fotoğraf kipi, ara sahne) başsız gövde ve kesik kollar görünmez: gölgeyi atan bütün
## gövde kendisi çizilir, dizgin onun yumruklarına gider
func _dis_goz(b: bool) -> void:
	_dis = b
	_golge_kip(b)
	if is_instance_valid(_govde):
		_govde.visible = not b
	for e: Node3D in _el_kok:
		e.visible = not b
	(_kayis[2] as Node3D).visible = not b


func _golge_kip(gorunur: bool) -> void:
	if is_instance_valid(_golge):
		for m in _golge.find_children("*", "GeometryInstance3D", true, false):
			(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if gorunur \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


## Eller önce tutunur (binerken gövdeden önce görünür)
func eller(b: bool) -> void:
	for e: Node3D in _el_kok:
		e.visible = b


func bagla(halka: Vector3) -> void:
	_halka = halka
	(_kayis[3] as Node3D).visible = halka != Vector3.INF


# ---------------------------------------------------------------- gövde

func _govde_kur() -> void:
	for n: Node in [_govde, _golge] + _el_kok:
		if is_instance_valid(n):
			n.queue_free()
	_govde = null
	_golge = null
	_el = []
	_el_kok = []
	if pl == null:
		return
	_model = pl._me_model() + pl._kol_adi()
	var s: Array = _sablon.get(_model, [])
	if s.is_empty() or not is_instance_valid(s[0]):
		s = _sablon_al()
		if not s.is_empty():
			_sablon[_model] = s
	if not s.is_empty():
		goz = oturma + (s[2] as Vector3)
	for i in 2:
		var sg := 1.0 if i == 0 else -1.0      # at +Z'ye bakar: sol yan +X
		_yum[i] = goz + Vector3(sg * EL_ARA, -EL_ASAGI, EL_ILERI)
	if not s.is_empty():
		_govde = (s[0] as Node3D).duplicate()
		_golge = (s[1] as Node3D).duplicate()
		for n: Node3D in [_govde, _golge]:
			n.transform = Transform3D(Basis.IDENTITY, oturma) * n.transform
			add_child(n)
	_eller_kur()
	if _govde != null:
		_kollar(_iskelet(_govde))
		var sk := _iskelet(_golge)
		for i in 2:
			var b := sk.find_bone("L_Avuc" if i == 0 else "R_Avuc")
			b = b if b >= 0 else sk.find_bone("L_Hand" if i == 0 else "R_Hand")
			_el_dis[i] = global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(b).origin) if b >= 0 else _yum[i]


static func _iskelet(n: Node) -> Skeleton3D:
	var l := n.find_children("*", "Skeleton3D", true, false)
	return n as Skeleton3D if n is Skeleton3D else (l[0] if not l.is_empty() else null)


## Oyuncunun o anki kıyafetindeki kişi modelini "ride" duruşuna getirip iki donuk kopya alır; kişi hemen silinir.
## Döner: [gövde, gölge, göz (oturma noktasına göre)] ya da []
func _sablon_al() -> Array:
	var me: Person = pl._me_person()
	me.visible = false
	at.add_child(me)
	me.remove_from_group("persons")
	me.transform = Transform3D.IDENTITY
	me.set_activity("ride")
	var GD = load("res://scripts/npc/g_deri.gd")
	var gd = GD.hemen(me)
	if gd == null or gd.skel == null:
		me.queue_free()
		return []
	for i in 40:                                  # duruş yumuşayarak oturur: beklemeden ilerletilir
		me.rig.update(0.1, false, false)
	gd.poz_aktar()
	var sk: Skeleton3D = gd.skel
	var mt := at.global_transform.affine_inverse()
	var top := Vector3.ZERO
	var bas := Vector3(0, 0.8, 0.0)
	var n := 0
	for i in sk.get_bone_count():
		var ad := sk.get_bone_name(i).to_lower()
		var p := mt * (sk.global_transform * sk.get_bone_global_pose(i).origin)
		if ad.ends_with("thigh") or ad.ends_with("upleg"):
			top += p
			n += 1
		elif ad == "head":
			bas = p
	if n == 0:
		me.queue_free()
		return []
	top /= n
	# Uyluk eklemleri eyerin UYLUK_YARI üstünde (Horse._oturus_olc ile aynı ölçü): kök buna göre kayar
	var kok := Vector3(0, -(top.y - Horse.UYLUK_YARI), -top.z)
	var govde := gd.model.duplicate() as Node3D
	var golge := gd.model.duplicate() as Node3D
	var xf: Transform3D = Transform3D(Basis.IDENTITY, kok) * (mt * (gd.model as Node3D).global_transform)
	for k: Node3D in [govde, golge]:
		k.transform = xf
		k.visible = true
		for m in k.find_children("*", "GeometryInstance3D", true, false):
			(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if k == golge \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	me.queue_free()
	return [govde, golge, bas + kok + Vector3(0, 0.125, 0.085)]


## Görünen gövde: baş boyunun içinde küçülür (kamera orada), üst kollar HandRig'in koluna uzanır, ön kol ve el küçülür
## (ön kol ve el HandRig'inki)
func _kollar(sk: Skeleton3D) -> void:
	if sk == null:
		return
	var boyun := sk.find_bone("NeckTwist01")
	if boyun < 0:
		boyun = sk.find_bone("Head")
	var inv := (global_transform.affine_inverse() * sk.global_transform).affine_inverse()
	if boyun >= 0:
		# baş ve boyun yakanın içine iner: aşağı bakınca kesik boyun görünmez
		var gb := sk.get_bone_global_pose(boyun)
		var pb := sk.get_bone_global_pose(sk.get_bone_parent(boyun))
		sk.set_bone_pose_position(boyun, pb.affine_inverse() * (gb.origin + inv.basis * Vector3(0, -0.10, -0.015)))
		sk.set_bone_pose_scale(boyun, Vector3.ONE * 0.001)
	for i in 2:
		var h := "L_" if i == 0 else "R_"
		var bu := sk.find_bone(h + "Upperarm")
		var bf := sk.find_bone(h + "Forearm")
		if bu < 0 or bf < 0:
			continue
		if not _el.is_empty():
			var dirsek: Vector3 = inv * _dirsek[i]
			var gu := sk.get_bone_global_pose(bu)
			var e0 := sk.get_bone_global_pose(bf).origin
			var d0 := (e0 - gu.origin).normalized()
			var d1 := (dirsek - gu.origin).normalized()
			var R := Basis(Quaternion(d0, d1))
			var par := sk.get_bone_global_pose(sk.get_bone_parent(bu))
			sk.set_bone_pose_rotation(bu, (par.basis.inverse() * R * gu.basis).get_rotation_quaternion())
		sk.set_bone_pose_scale(bf, Vector3.ONE * 0.001)


var _dirsek: Array = [Vector3.ZERO, Vector3.ZERO]


## Dizgini tutan iki el: yumruk, başparmak üstte, kol omuza doğru
func _eller_kur() -> void:
	var ad := pl._kol_adi()
	for i in 2:
		var sg := 1.0 if i == 0 else -1.0
		var k := Node3D.new()
		k.name = "El%d" % i
		add_child(k)
		_el_kok.append(k)
		var r := HandRig.new(pl._skin_color() if pl.has_method("_skin_color") else Color("e6ad88"), pl._sleeve_color(), pl._cuff_color())
		r.kol = ad
		if i == 0:
			r.scale = Vector3(-1, 1, 1)
		k.add_child(r)
		# Dizgin tutuşu: kapalı yumruk, başparmak düz ve işaret parmağının üstünde; kayış yumruğun içinden geçer. Açılar kol
		# modellerinin dördünde de denendi (HandRig.curl'ün yumruğunda başparmak avucun içinden serçe parmağa iniyor)
		r.pose("sap")
		for f in 4:
			(r.fingers[f][0] as Node3D).rotation_degrees = Vector3([-80, -83, -85, -86][f], 0, 0)
			(r.fingers[f][1] as Node3D).rotation_degrees = Vector3([-100, -102, -104, -106][f], 0, 0)
		(r.thumb[0] as Node3D).rotation_degrees = Vector3(-46, 2, -33)
		(r.thumb[1] as Node3D).rotation_degrees = Vector3.ZERO
		(r.thumb[2] as Node3D).rotation_degrees = Vector3(-8, 0, 0)
		r.socket.position = Vector3(0, -0.034, -0.068)
		var omuz := goz + Vector3(sg * 0.22, -0.2, -0.02)
		var yum: Vector3 = _yum[i]
		# dirsek: omuzdan yumruğa giden iki kemik (üst kol 0,245, ön kol + yumruk 0,36), dışa ve aşağı bükük
		var d := yum - omuz
		var L := clampf(d.length(), 0.2, 0.59)
		var x := (0.245 * 0.245 - 0.36 * 0.36 + L * L) / (2.0 * L)
		var y := sqrt(maxf(0.245 * 0.245 - x * x, 0.0))
		var dn := d.normalized()
		var pol := Vector3(sg * 0.55, -1.0, -0.2)
		pol = (pol - dn * pol.dot(dn)).normalized()
		_dirsek[i] = omuz + dn * x + pol * y
		var kol: Vector3 = (_dirsek[i] as Vector3) - yum
		# avuç çerçevesi: başparmak yukarı ve hafif içe, avuç içe, parmaklar ileri (kolun doğrultusunda)
		var on := (-kol).normalized()
		on = (on + Vector3(-sg * 0.25, -0.05, 0.35)).normalized()
		var bas := Vector3(-sg * 0.45, 0.88, -0.1)
		bas = (bas - on * bas.dot(on)).normalized()
		_bas_yon[i] = bas
		var ic := bas.cross(on) if i == 0 else on.cross(bas)      # avucun baktığı yön (içe)
		if ic.x * sg > 0.0:
			ic = -ic
		var P := Basis(-bas, -ic, -on)
		r.yerlestir(P, kol, yum)
		# Parmak oynamıyor: el kemikleri bir kez yazılır. (Eskiden yarım saniye işleyip kapanıyordu; eller o sırada gizli olduğundan
		# parmaklar hiç kapanmıyor, dizgin açık avuçta duruyordu.)
		if r.model_mi():
			r._senkron()
		r.set_process(false)
		_el.append(r)




# ---------------------------------------------------------------- dizgin

## Kayış: tek birim ağ (24 parça, 6 kenar), eğrisi gölgelendiricide (dört denetim noktası); kare başına köşe yazılmaz
func _kayis_kur() -> MeshInstance3D:
	if _tup == null:
		var V := PackedVector3Array()
		var N := PackedVector3Array()
		var U := PackedVector2Array()
		var I := PackedInt32Array()
		const S := 24
		const K := 6
		for i in S + 1:
			for k in K + 1:
				V.append(Vector3(float(i) / S, 0, 0))
				N.append(Vector3.UP)
				U.append(Vector2(float(i) / S, float(k) / K))
		for i in S:
			for k in K:
				var a := i * (K + 1) + k
				I.append_array([a, a + 1, a + K + 1, a + 1, a + K + 2, a + K + 1])
		var ar := []
		ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX] = V
		ar[Mesh.ARRAY_NORMAL] = N
		ar[Mesh.ARRAY_TEX_UV] = U
		ar[Mesh.ARRAY_INDEX] = I
		_tup = ArrayMesh.new()
		_tup.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	if _golgelendirici == null:
		_golgelendirici = Shader.new()
		_golgelendirici.code = """shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;
uniform vec3 p0; uniform vec3 p1; uniform vec3 p2; uniform vec3 p3;
uniform float en = 0.0085;
uniform float kal = 0.0022;
uniform vec3 renk : source_color = vec3(0.29, 0.19, 0.13);
void vertex() {
	float t = UV.x;
	float s = 1.0 - t;
	vec3 b = s*s*s*p0 + 3.0*s*s*t*p1 + 3.0*s*t*t*p2 + t*t*t*p3;
	vec3 d = 3.0*s*s*(p1 - p0) + 6.0*s*t*(p2 - p1) + 3.0*t*t*(p3 - p2);
	d = length(d) > 0.0001 ? normalize(d) : vec3(0.0, 0.0, 1.0);
	vec3 y = abs(d.y) < 0.96 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0);
	vec3 k = normalize(cross(d, y));
	vec3 u = cross(k, d);
	float a = UV.y * TAU;
	VERTEX = b + u * cos(a) * en + k * sin(a) * kal;
	NORMAL = normalize(u * cos(a) * kal + k * sin(a) * en);
}
void fragment() {
	float kenar = abs(cos(UV.y * TAU));
	ALBEDO = renk * mix(1.0, 0.72, smoothstep(0.72, 0.95, kenar));
	ROUGHNESS = 0.75;
}
"""
	var mi := MeshInstance3D.new()
	mi.name = "Dizgin"
	mi.mesh = _tup
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-3.0, -1.0, -2.0), Vector3(6.0, 4.5, 6.5))
	mi.set_meta("birlik_yok", true)
	var m := ShaderMaterial.new()
	m.shader = _golgelendirici
	mi.material_override = m
	add_child(mi)
	if _kayis.size() == 3:      # bağlama ipi: kenevir, yuvarlak
		m.set_shader_parameter("renk", Color("a08a62"))
		m.set_shader_parameter("en", 0.009)
		m.set_shader_parameter("kal", 0.008)
		mi.visible = false
	return mi


## Dizginin boynun yanından geçmesi için ara noktalar (bir kez; Horse'un kesit tablosuyla): eğri, yolun 1/3 ve 2/3'ünden geçer
func _ara_noktalar() -> void:
	if at._hm == null:
		return
	var inv := global_transform.affine_inverse()
	for i in 2:
		var sg := 1.0 if i == 0 else -1.0
		var gem := at._hm.gem_konumu(sg)
		for tur in 2:
			var bas0: Vector3 = _yum[i] - (_bas_yon[i] as Vector3) * YUMRUK if tur == 0 else _el_dis[i]
			var yol := at._dizgin_yol(gem, global_transform * bas0, sg)
			var n := yol.size() - 1
			var P0 := inv * yol[0]
			var P3 := inv * yol[n]
			var q1 := inv * yol[int(n / 3.0)]
			var q2 := inv * yol[int(n * 2.0 / 3.0)]
			var P1 := (P0 * -5.0 + q1 * 18.0 - q2 * 9.0 + P3 * 2.0) / 6.0
			var P2 := (P0 * 2.0 - q1 * 9.0 + q2 * 18.0 - P3 * 5.0) / 6.0
			P1.x += sg * 0.02            # eğri iki noktanın arasında yelenin içine girmesin
			P2.x += sg * 0.03
			if tur == 0:
				_ek1[i] = P1 - P0.lerp(P3, 1.0 / 3.0)
				_ek2[i] = P2 - P0.lerp(P3, 2.0 / 3.0)
			else:
				_ek1b[i] = P1 - P0.lerp(P3, 1.0 / 3.0)
				_ek2b[i] = P2 - P0.lerp(P3, 2.0 / 3.0)


func _egri(k: int, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var m := (_kayis[k] as MeshInstance3D).material_override as ShaderMaterial
	m.set_shader_parameter("p0", a)
	m.set_shader_parameter("p1", b)
	m.set_shader_parameter("p2", c)
	m.set_shader_parameter("p3", d)


# ---------------------------------------------------------------- kare

## Eyer kemiğiyle gezer; binici yokuşta doğrulur (gövde atla birlikte arkaya yatmaz). cek: dizgin çekişi, uzan: ellerin öne
## gitmesi, don: dönüş (sola +), hepsi −1..1. Atın düğümü yazıldıktan sonra çağrılır.
func yenile(delta: float, cek := 0.0, uzan := 0.0, don := 0.0) -> void:
	if at._hm == null:
		return
	var ey := at.global_transform.affine_inverse() * at._hm.global_transform * at._hm.eyer_delta()
	if _binili:
		var yatis := -asin(clampf((at.global_basis * ey.basis.z).y, -0.5, 0.5))      # burun yukarıdaysa eksi
		ey = ey * Transform3D(Basis.IDENTITY, oturma) * Transform3D(Basis(Vector3.RIGHT, -yatis * 0.75), Vector3.ZERO) \
			* Transform3D(Basis.IDENTITY, -oturma)
	transform = ey
	if _binili and pl != null and pl.camera != null and pl.camera.current == _dis:
		_dis_goz(not pl.camera.current)
	var k := clampf(delta * 6.0, 0.0, 1.0)
	_cek = lerpf(_cek, cek, k)
	_uzan = lerpf(_uzan, uzan, k)
	_don = lerpf(_don, don, k)
	var inv := global_transform.affine_inverse()
	var g := [inv * at._hm.gem_konumu(1.0), inv * at._hm.gem_konumu(-1.0)]
	if _binili:
		for i in 2:
			var sg := 1.0 if i == 0 else -1.0
			var P3: Vector3 = g[i]
			var ofs := Vector3(sg * 0.035 * maxf(0.0, _don * sg), -0.015 * _cek, -0.075 * _cek + 0.06 * _uzan - 0.03 * maxf(0.0, _don * sg))
			(_el_kok[i] as Node3D).position = ofs
			var P0: Vector3 = (_yum[i] as Vector3) + ofs - (_bas_yon[i] as Vector3) * YUMRUK if not _dis else _el_dis[i]
			var ger := 1.0 - 0.35 * _cek            # çekilince gerilir
			var e1: Vector3 = _ek1[i] if not _dis else _ek1b[i]
			var e2: Vector3 = _ek2[i] if not _dis else _ek2b[i]
			_egri(i, P0, P0.lerp(P3, 1.0 / 3.0) + e1 * Vector3(1.0, ger, ger), P0.lerp(P3, 2.0 / 3.0) + e2, P3)
		# iki yumruğun arasındaki gevşek kayış: başparmağın üstünden çıkar, Tolga'ya doğru sarkar
		var a: Vector3 = (_yum[0] as Vector3) + (_el_kok[0] as Node3D).position + (_bas_yon[0] as Vector3) * YUMRUK
		var b: Vector3 = (_yum[1] as Vector3) + (_el_kok[1] as Node3D).position + (_bas_yon[1] as Vector3) * YUMRUK
		_egri(2, a, a + Vector3(-0.012, -0.075, -0.06), b + Vector3(0.012, -0.075, -0.06), b)
	if _halka != Vector3.INF:
		var h := inv * _halka
		var u: Vector3 = g[0].lerp(g[1], 0.5) + Vector3(0, -0.05, -0.03)
		var sark := maxf(0.0, 1.5 - u.distance_to(h)) * 0.45 + 0.06
		_egri(3, u, u.lerp(h, 0.33) - Vector3(0, sark, 0), u.lerp(h, 0.67) - Vector3(0, sark, 0), h)
