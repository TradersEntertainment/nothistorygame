class_name CharKit
extends RefCounted
## Karakter parçaları (Person, Hikmet, Soldier ortak): oyuncak blok yerine yuvarlak, yumuşak ışıklı,
## karikatür oranlı gövde. İskelet (kalça, omuz, baş, göz düğümleri) aynı kalır: Rig animasyonları değişmez.
## Mizah yüzde: büyük gözler (ak + bebek), iri burun, kalın kaşlar, kıvrık bıyık.

const Bekle := preload("res://scripts/veri/bekle.gd")

const SEG := 14
static var _mats: Dictionary = {}


## Karakter malzemesi: sarmalayan yumuşak ışık (toon değil), hafif kenar ışığı; dış hat korunur.
static func mat(c: Color, outline := true) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [c.to_html(), outline, Props.outlines]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.roughness = 0.78
	m.metallic_specular = 0.25
	m.rim_enabled = true
	m.rim = 0.22
	m.rim_tint = 0.5
	if outline and Props.outlines:
		m.next_pass = _outline()
	_mats[key] = m
	return m


static var _ol: StandardMaterial3D
static func _outline() -> StandardMaterial3D:
	if _ol == null:
		_ol = StandardMaterial3D.new()
		_ol.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ol.albedo_color = Props.OUTLINE_COLOR
		_ol.cull_mode = BaseMaterial3D.CULL_FRONT
		_ol.grow = true
		_ol.grow_amount = Props.OUTLINE_WIDTH * 0.7
		_ol.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED      # gölge geçişine girmez (bkz. Props._outline_mat)
	return _ol


static func _mi(parent: Node3D, mesh: Mesh, pos: Vector3, c: Color, rot := Vector3.ZERO, scl := Vector3.ONE, outline := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if hayalet:
		_hy[mi] = [mesh, c, outline]      # ağ ekran kartına çıkmaz: birleştirme kaydından ya da bake sonunda takılır
	else:
		mi.mesh = mesh
		mi.material_override = mat(c, outline)
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


## Yuvarlak uçlu, istenirse incelen boru (uzuv, gövde). pos: merkez.
static func capsule(parent: Node3D, r: float, h: float, pos: Vector3, c: Color, rot := Vector3.ZERO, r_top := -1.0, outline := true) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees = rot
	parent.add_child(n)
	var rt := r if r_top < 0.0 else r_top
	var body := h - (r + rt) * 0.5
	var cm := CylinderMesh.new()
	cm.bottom_radius = r
	cm.top_radius = rt
	cm.height = maxf(body, 0.01)
	cm.radial_segments = SEG if maxf(r, rt) >= 0.045 else 10
	cm.rings = 1
	_mi(n, cm, Vector3.ZERO, c, Vector3.ZERO, Vector3.ONE, outline)
	_mi(n, _sphere(r, 10), Vector3(0, -body * 0.5, 0), c, Vector3.ZERO, Vector3.ONE, outline)
	_mi(n, _sphere(rt, 10), Vector3(0, body * 0.5, 0), c, Vector3.ZERO, Vector3.ONE, outline)
	return n


static func _sphere(r: float, rings := 10) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	# Küçük parçalar (dudak, burun kanadı, kirpik ucu, parmak) daha az dilimle: kafa başına ~4 bin köşe azalır,
	# pişirme (CharKit.bake) ve kalabalıkta kurulum süresi düşer; o boyutta köşeli görünmez
	s.radial_segments = SEG + 2 if r >= 0.045 else (12 if r >= 0.025 else 10)
	s.rings = rings if r >= 0.045 else mini(rings, 7 if r >= 0.025 else 6)
	return s


static func ball(parent: Node3D, r: float, pos: Vector3, c: Color, scl := Vector3.ONE, outline := true) -> MeshInstance3D:
	return _mi(parent, _sphere(r), pos, c, Vector3.ZERO, scl, outline and r >= 0.04)


## Bacak: kalçadan (pivot) aşağı uyluk, dizde ikinci eklem (döner: dizden aşağısı), baldır ve yuvarlak ayakkabı.
## Döner: diz düğümü (Rig bükülmeyi buradan verir). length: kalça-taban.
static func leg(pivot: Node3D, pants: Color, shoe: Color, length := 0.66, r := 0.085) -> Node3D:
	var thigh := length * 0.5
	capsule(pivot, r, thigh + r * 0.5, Vector3(0, -thigh * 0.5, 0), pants, Vector3.ZERO, r * 0.92)
	var knee := Node3D.new()
	knee.name = "Knee"
	knee.position = Vector3(0, -thigh, 0)
	pivot.add_child(knee)
	var shin := length - thigh
	capsule(knee, r * 0.88, shin, Vector3(0, -shin * 0.5 + 0.02, 0), pants, Vector3.ZERO, r * 0.8)
	# Ayak bileği (üçüncü eklem): ayakkabı buna bağlı; Rig tabanı zemine paralel tutar (yürürken basar, otururken düz)
	var ankle := Node3D.new()
	ankle.name = "Ankle"
	ankle.position = Vector3(0, -shin + 0.075, 0)
	knee.add_child(ankle)
	ball(ankle, 0.075, Vector3(0, -0.03, 0.05), shoe, Vector3(1.0, 0.62, 1.75))
	ball(ankle, 0.05, Vector3(0, -0.015, 0.15), shoe.lightened(0.05), Vector3(1.1, 0.7, 1.0), false)
	return knee


## Dizin ayak bileği düğümü (ayakkabıya eklenen çizme, terlik buraya); yoksa diz
static func ankle_of(knee: Node3D) -> Node3D:
	var a := knee.get_node_or_null("Ankle") as Node3D
	return a if a else knee


## Kol: omuzdan (pivot) aşağı pazu, dirsekte ikinci eklem (önkol, bilek, eldiven gibi el, başparmak).
## Döner: dirsek düğümü.
static func arm(pivot: Node3D, sleeve: Color, skin: Color, length := 0.52, r := 0.068) -> Node3D:
	var upper := length * 0.5
	capsule(pivot, r * 0.95, upper + r * 0.4, Vector3(0, -upper * 0.5 + 0.01, 0), sleeve, Vector3.ZERO, r)
	var elbow := Node3D.new()
	elbow.name = "Elbow"
	elbow.position = Vector3(0, -upper, 0)
	pivot.add_child(elbow)
	var fore := length - upper
	capsule(elbow, r * 0.82, fore, Vector3(0, -fore * 0.5 + 0.02, 0), sleeve, Vector3.ZERO, r * 0.92)
	ball(elbow, r * 0.95, Vector3(0, -fore + 0.06, 0), sleeve.darkened(0.12), Vector3(1.05, 0.45, 1.05), false)
	# El bileği (üçüncü eklem): el ve başparmak buna bağlı; Rig önkolun salınımını hafif gecikmeyle izletir
	var wrist := Node3D.new()
	wrist.name = "Wrist"
	wrist.position = Vector3(0, -fore + 0.035, 0.005)
	elbow.add_child(wrist)
	ball(wrist, 0.058, Vector3(0, -0.045, 0.005), skin, Vector3(0.9, 1.1, 0.75))
	ball(wrist, 0.022, Vector3(0.0, -0.025, 0.05), skin, Vector3(1, 1.3, 1), false)
	elbow.set_meta("hand", Vector3(0, -fore - 0.01, 0.01))     # avucun ortası (Rig.reach eli buraya götürür)
	return elbow


## Gövde: yuvarlak omuzlu, bele doğru daralan (ya da göbekli) gövde; boyun.
static func torso(body: Node3D, coat: Color, skin: Color, width := 0.25, belly := 0.0, neck_y := 1.32) -> void:
	capsule(body, width * 0.9, 0.62, Vector3(0, 1.0, 0), coat, Vector3.ZERO, width)
	# Omuz yuvarlaklığı
	ball(body, width * 1.02, Vector3(0, 1.2, 0), coat, Vector3(1.12, 0.55, 0.85))
	if belly > 0.0:
		# Göbek: gövdeden taşan ayrı bir top değil, gövdenin önünü hafifçe dolduran yumru
		ball(body, width * 0.92, Vector3(0, 0.9, 0.02 + belly * 0.05), coat, Vector3(1.0, 1.05, 0.9 + belly * 0.15), false)
	var nm := CylinderMesh.new()
	nm.top_radius = 0.065
	nm.bottom_radius = 0.075
	nm.height = 0.14
	nm.radial_segments = SEG
	_mi(body, nm, Vector3(0, neck_y, 0), skin, Vector3.ZERO, Vector3.ONE, false)


## Yüz hizaları (r biriminde): göz, kaş, burun ucu, ağız. Gözlük ve yüz eşyaları bunlara göre konur.
const EYE_Y := 0.08
const BROW_Y := 0.3
const NOSE_Y := -0.27
const MOUTH_Y := -0.58


## Yüz: kafa (kafatası + çene), kulaklar, burun (köprü, uç, kanatlar), badem gözler (ak, iris, bebek, kapak ve kirpik
## çizgisi; eyes düğümüne), ince kaşlar (brows), dudaklı ağız. Döner: ağız açıklığı (konuşma animasyonu ölçekler).
## Olgun oranlı: yüzün alt yarısı uzun, gözler küçük ve kapaklı, burun yüze oturur (eski iri top burun ve patlak
## gözler çocuksu duruyordu).
## spec (hepsi isteğe bağlı): head (baş ölçeği), nose ("round"/"long"/"hook"/"button"/"bulb"/"potato"), nose_s, eye_s, eye_gap,
## lid (göz kapağı 0..0.6), brow (kalınlık), brow_tilt (derece; + kızgın, - endişeli), unibrow, ears, mouth_w, blush,
## wrinkles, chin (çene çıkıntısı 0..1), bags (göz altı torbası), eye_color, young (çocuk: yumuşak hatlar).
static func face(head: Node3D, eyes: Node3D, brows: Node3D, skin: Color, hair: Color, r := 0.2, nose := 1.0, spec := {}) -> MeshInstance3D:
	var hs: Vector3 = spec.get("head", Vector3(1.0, 1.06, 0.98))
	var young: bool = spec.get("young", false)
	ball(head, r, Vector3.ZERO, skin, hs)
	# Çene ve yanaklar: yüzün alt yarısı kafatasından aşağı uzar (bebek kafası gibi tek küre durmasın)
	var jaw := 0.85 if young else 1.0
	ball(head, r * 0.74, Vector3(0, -r * 0.5 * jaw, r * 0.1), skin, Vector3(hs.x * (0.98 if young else 0.94), 0.8 * jaw, hs.z * 1.04))
	var fd := face_detail(head)
	var chin: float = spec.get("chin", 0.0)
	ball(fd, r * (0.24 + chin * 0.08), Vector3(0, -r * (0.9 if not young else 0.78), r * (0.56 + chin * 0.06)), skin,
		Vector3(1.2, 0.78, 0.92), false)
	# Kulaklar: küçük, kafaya yatık
	var es: float = spec.get("ears", 1.0)
	for sx: int in [-1, 1]:
		ball(head, r * 0.17 * es, Vector3(sx * r * 0.96 * hs.x, -r * 0.08, -0.005), skin.darkened(0.05), Vector3(0.42, 1.0, 0.72), false)
	# Burun: alından inen köprü, uç, iki kanat (çizgisiz: yüze oturur)
	var ns: float = spec.get("nose_s", 1.0) * lerpf(1.0, nose, 0.4)
	var nc := skin.darkened(0.07)
	var nt := str(spec.get("nose", "round"))
	# "potato": Hikmet amcanın burnu (karakteristik ve karikatür: iri, hafif sarkık, ucu pembe, kanatları dolgun)
	var tip_y := r * NOSE_Y * (1.15 if nt == "long" else (0.8 if nt == "button" else (1.04 if nt == "potato" else 1.0)))
	var tip_z := _surf(r, hs, 0.0, tip_y) + r * 0.13 * ns * (1.2 if nt in ["long", "hook"] else (0.8 if nt == "button" else (1.35 if nt == "potato" else 1.0)))
	var top_y := r * (EYE_Y - 0.02)
	var top_z := _surf(r, hs, 0.0, top_y) + r * 0.02
	var mid := Vector3(0, (top_y + tip_y) * 0.5, (top_z + tip_z) * 0.5 - r * 0.03)
	var blen := Vector3(0, top_y - tip_y, top_z - tip_z).length()
	var ang := rad_to_deg(atan2(top_z - tip_z, top_y - tip_y))
	var br := capsule(fd, r * 0.078 * ns, blen, mid, nc, Vector3(ang, 0, 0), r * 0.055 * ns, false)
	br.scale = Vector3(1.0, 1.0, 1.15)
	if young:
		br.visible = false
	var tip_r := r * 0.095 * ns * (1.45 if nt == "bulb" else (0.8 if nt == "button" else (1.8 if nt == "potato" else 1.0)))
	var tip_c := nc.lerp(Color("c86a5e"), 0.18) if nt == "bulb" else (nc.lerp(Color("d0706a"), 0.3) if nt == "potato" else nc)
	ball(fd, tip_r, Vector3(0, tip_y - (r * 0.02 if nt == "hook" else (r * 0.03 if nt == "potato" else 0.0)), tip_z - tip_r * 0.5), tip_c,
		Vector3(1.12, 1.05, 1.0) if nt == "potato" else Vector3(1.12, 0.95, 1.0), false)
	if nt == "hook":
		# Kemerli burun (Fatih portrelerindeki gibi): köprünün ortasında çıkıntı
		ball(fd, r * 0.06 * ns, mid + Vector3(0, r * 0.03, r * 0.045), nc, Vector3(0.9, 1.4, 1.0), false)
	var wing := 1.6 if nt == "potato" else 1.0
	for sx: int in [-1, 1]:
		ball(fd, r * 0.055 * ns * wing, Vector3(sx * r * 0.075 * ns * (1.45 if nt == "potato" else 1.0), tip_y - r * 0.035 * wing, tip_z - r * 0.07 * wing),
			nc.darkened(0.03), Vector3(1.0, 0.8, 0.9), false)
	# Hafif yanak kızarıklığı (yalnız tarifte istenirse, çok soluk)
	if spec.get("blush", false):
		for sx: int in [-1, 1]:
			var bx := sx * r * 0.5 * hs.x
			ball(fd, r * 0.15, Vector3(bx, -r * 0.3, _surf(r, hs, bx, -r * 0.3) - r * 0.06), skin.lerp(Color("d8706a"), 0.14), Vector3(1.0, 0.6, 0.35), false)
	# Kırışıklıklar: alın çizgileri ve burun-ağız çizgileri; göz altı torbaları
	var wc := skin.darkened(0.22)
	if spec.get("wrinkles", false):
		for k in 2:
			var wy := r * (0.52 + k * 0.1)
			var w := capsule(fd, r * 0.01, r * (0.46 - k * 0.08), Vector3(0, wy, _surf(r, hs, 0.0, wy) - r * 0.008), wc, Vector3(0, 0, 90), -1.0, false)
			w.scale = Vector3(1, 1, 0.5)
		for sx: int in [-1, 1]:
			var fy := r * (MOUTH_Y + NOSE_Y) * 0.5
			var fx := sx * r * 0.2
			var f := capsule(fd, r * 0.01, r * 0.3, Vector3(fx, fy, _surf(r, hs, fx, fy) + r * 0.02), wc, Vector3(0, 0, sx * 22.0), -1.0, false)
			f.scale = Vector3(1, 1, 0.5)
	# Gözler: badem biçimli ak, renkli iris, bebek, parlama; üst kapak ve kirpik çizgisi gözü daraltır.
	# Göz düğümü kırpma/bakış için Rig'e gider (kırparken düğüm dikeyde ezilir).
	var eys: float = spec.get("eye_s", 1.0)
	eys = lerpf(1.0, eys, 0.5) * (1.12 if young else 1.0)
	var gap: float = lerpf(0.33, float(spec.get("eye_gap", 0.36)), 0.5)
	var lid: float = spec.get("lid", 0.0)
	var iris_c: Color = spec.get("eye_color", Color("4a3222"))
	var ey := r * EYE_Y
	eyes.position = Vector3(0, ey, _surf(r, hs, r * gap, ey) - r * 0.045)
	var lid_c := skin.darkened(0.04)
	for sx: int in [-1, 1]:
		var x := sx * r * gap
		ball(eyes, r * 0.145 * eys, Vector3(x, 0, 0), Color("ece6dc"), Vector3(1.2, 0.78, 0.55), false)
		# İris, bebek ve parlama akla birlikte öne gelir: derinlik de eys ile ölçeklenir. Eskiden yalnız yarıçap
		# büyüyordu; büyük gözlülerde (Vlad, Radu: eye_s 1.2–1.3, çocuk ×1.12) iris akın içinde kalıyor, göz
		# bembeyaz ve kapalı görünüyordu (v0.99.16, kullanıcı notu).
		ball(eyes, r * 0.08 * eys, Vector3(x, -r * 0.004, r * 0.052 * eys), iris_c, Vector3(1.0, 1.0, 0.45), false)
		ball(eyes, r * 0.04 * eys, Vector3(x, -r * 0.004, r * 0.075 * eys), Color("120e0c"), Vector3(1.0, 1.0, 0.4), false)
		ball(eyes, r * 0.017 * eys, Vector3(x + r * 0.026 * eys, r * 0.024 * eys, r * 0.088 * eys), Color.WHITE, Vector3.ONE, false)
		# Üst kapak (deri): akın üst dörtte birini örter; lid ile ağırlaşır (uykulu, yorgun, şüpheci)
		var ly := r * (0.135 - lid * 0.055) * eys
		ball(eyes, r * 0.15 * eys, Vector3(x, ly, r * 0.012 * eys), lid_c, Vector3(1.24, 0.5, 0.62), false)
		# Kirpik çizgisi: kapağın alt kenarında koyu ince çizgi
		var lash := capsule(eyes, r * 0.013, r * 0.3 * eys, Vector3(x, ly - r * 0.07 * eys, r * 0.062 * eys), Color("2a1c16"), Vector3(0, 0, 90 - sx * 7.0), r * 0.008, false)
		lash.scale = Vector3(1, 1, 0.55)
		# Alt kapak: akın altını hafifçe örter (badem biçimi)
		ball(eyes, r * 0.13 * eys, Vector3(x, -r * 0.135 * eys, r * 0.008 * eys), lid_c, Vector3(1.22, 0.42, 0.58), false)
		if spec.get("bags", false):
			ball(eyes, r * 0.12 * eys, Vector3(x, -r * 0.16 * eys, r * 0.014), skin.darkened(0.12), Vector3(1.15, 0.3, 0.5), false)
	# Kaşlar: ince, uca doğru incelen; + iç uçlar aşağı (kızgın, sert), - iç uçlar yukarı (endişeli, çekingen)
	var bt: float = spec.get("brow", 1.0)
	var tilt: float = spec.get("brow_tilt", 8.0) * 0.7
	var by := r * BROW_Y
	brows.position = Vector3(0, by, _surf(r, hs, r * gap, by) - r * 0.015)
	var bc := hair.darkened(0.2)
	var thick := r * (0.028 + 0.016 * bt) * (0.8 if young else 1.0)
	if spec.get("unibrow", false):
		var u := capsule(brows, thick, r * 0.86, Vector3(0, 0, 0), bc, Vector3(0, 0, 90), thick * 0.75, false)
		u.scale = Vector3(1, 1, 0.6)
	else:
		for sx: int in [-1, 1]:
			var b := capsule(brows, thick, r * 0.36, Vector3(sx * r * (gap + 0.02), 0, 0), bc, Vector3(0, 0, 90 + sx * tilt), thick * 0.55, false)
			b.scale = Vector3(1, 1, 0.6)
	# Ağız: dudaklar (üst ince, alt dolgun) ve aralarındaki koyu açıklık (konuşurken açılır)
	var mw: float = lerpf(1.0, float(spec.get("mouth_w", 1.0)), 0.6)
	var my := r * MOUTH_Y * (0.92 if young else 1.0)
	var mz := maxf(_surf(r, hs, 0.0, my), r * 0.72) + r * 0.08
	var lip := skin.darkened(0.2).lerp(Color("a8544c"), 0.3)
	ball(fd, r * 0.13 * mw, Vector3(0, my + r * 0.032, mz - r * 0.02), lip, Vector3(1.0, 0.22, 0.42), false)
	ball(fd, r * 0.115 * mw, Vector3(0, my - r * 0.036, mz - r * 0.018), lip.lightened(0.06), Vector3(1.0, 0.3, 0.45), false)
	var mouth := ball(head, r * 0.12 * mw, Vector3(0, my, mz - r * 0.012), Color("3a1a18"), Vector3(1.0, 0.22, 0.35), false)
	return mouth


## Kafanın dış hatsız yüz ayrıntısı düğümü (yoksa kurulur)
static func face_detail(head: Node3D) -> Node3D:
	var fd := head.get_node_or_null("FaceDetail") as Node3D
	if fd == null:
		fd = Node3D.new()
		fd.name = "FaceDetail"
		head.add_child(fd)
	return fd


## Yüz yüzeyi: (x, y) noktasında kafa küresinin önünün z'si (yüz öğeleri yüze otursun diye)
static func _surf(r: float, hs: Vector3, x: float, y: float) -> float:
	var k := 1.0 - pow(x / (r * hs.x), 2.0) - pow(y / (r * hs.y), 2.0)
	return r * hs.z * sqrt(maxf(k, 0.05))


## Tasarlanmış yüzler (ana ve tarihî karakterler). Person görünüşünde "face": "fatih" gibi verilir.
const FACES := {
	"tolga": {"nose": "button", "nose_s": 1.2, "eye_s": 1.22, "eye_gap": 0.38, "brow": 0.9, "brow_tilt": -14.0, "head": Vector3(0.98, 1.1, 0.98), "mouth_w": 1.1},
	"fatih": {"nose": "hook", "nose_s": 1.15, "eye_s": 0.9, "eye_gap": 0.34, "lid": 0.3, "brow": 1.1, "brow_tilt": 12.0, "head": Vector3(0.94, 1.12, 0.98), "blush": false, "chin": 0.3},
	"emperor": {"nose": "long", "nose_s": 1.1, "eye_s": 0.9, "lid": 0.4, "bags": true, "wrinkles": true, "brow_tilt": -6.0, "head": Vector3(0.92, 1.15, 0.98), "blush": false},
	"giustiniani": {"nose": "long", "eye_s": 0.9, "brow": 1.3, "brow_tilt": 4.0, "chin": 0.8, "head": Vector3(1.06, 1.06, 0.98), "blush": false, "beard": "short"},
	"urban": {"nose": "bulb", "nose_s": 1.1, "eye_s": 1.05, "brow": 1.6, "brow_tilt": 16.0, "head": Vector3(1.12, 1.0, 1.0), "ears": 1.3, "mustache": "walrus"},
	"kadri": {"nose": "bulb", "eye_s": 0.85, "lid": 0.25, "brow": 1.4, "brow_tilt": 18.0, "head": Vector3(1.15, 1.02, 1.0), "mouth_w": 1.3, "mustache": "chevron"},
	"nihat": {"nose": "long", "nose_s": 0.9, "eye_s": 0.88, "lid": 0.35, "brow": 0.8, "brow_tilt": 0.0, "head": Vector3(0.9, 1.2, 0.98), "blush": false, "mouth_w": 0.8, "mustache": "pencil"},
	"lutfi": {"nose": "long", "nose_s": 1.2, "eye_s": 1.1, "brow_tilt": -14.0, "brow": 0.9, "head": Vector3(0.95, 1.1, 0.98), "mouth_w": 1.25},
	"niko": {"nose": "round", "nose_s": 1.2, "eye_s": 1.1, "brow": 1.3, "unibrow": true, "head": Vector3(1.1, 1.0, 1.0), "mouth_w": 1.3},
	"candarli": {"nose": "hook", "nose_s": 1.0, "eye_s": 0.85, "lid": 0.5, "wrinkles": true, "bags": true, "brow": 1.3, "brow_tilt": 14.0, "blush": false},
	"cardinal": {"nose": "long", "eye_s": 0.95, "lid": 0.3, "wrinkles": true, "brow_tilt": -4.0, "head": Vector3(0.95, 1.12, 0.98)},
}

const NOSES := ["round", "round", "long", "hook", "button", "bulb"]


## Figüranlar için tohumdan (seed) tutarlı ama birbirinden farklı yüz.
static func random_face(seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var heads := [Vector3(1.0, 1.06, 0.98), Vector3(0.92, 1.16, 0.98), Vector3(1.12, 0.98, 1.0), Vector3(1.04, 1.1, 1.0)]
	return {
		"head": heads[rng.randi() % heads.size()],
		"nose": NOSES[rng.randi() % NOSES.size()],
		"nose_s": rng.randf_range(0.85, 1.2),
		"eye_s": rng.randf_range(0.82, 1.2),
		"eye_gap": rng.randf_range(0.31, 0.41),
		"lid": 0.0 if rng.randf() < 0.6 else rng.randf_range(0.2, 0.5),
		"brow": rng.randf_range(0.75, 1.5),
		"brow_tilt": rng.randf_range(-12.0, 16.0),
		"unibrow": rng.randf() < 0.07,
		"ears": rng.randf_range(0.8, 1.3),
		"mouth_w": rng.randf_range(0.8, 1.25),
		"blush": rng.randf() < 0.5,
		"chin": 0.0 if rng.randf() < 0.7 else rng.randf_range(0.3, 0.9),
		"wrinkles": rng.randf() < 0.2,
		"bags": rng.randf() < 0.15,
		"mustache": ["curl", "walrus", "pencil", "chevron"][rng.randi() % 4],
		"beard": ["full", "goatee", "short"][rng.randi() % 3],
	}


## Bıyık: kıvrık ("curl"), pala ("walrus"), ince ("pencil"), kalın düz ("chevron").
static func mustache(head: Node3D, c: Color, r := 0.2, big := 1.0, style := "curl") -> void:
	# Burun ucuyla üst dudak arası; yüzeye yatık ve yassı, dış hatsız (yüz ayrıntısı)
	var fd := face_detail(head)
	var y := r * (MOUTH_Y + 0.13)
	var z := r * 0.9
	var bg := sqrt(big)
	match style:
		"toothbrush":
			# Burnun altında dar, kare bir yama (Büro'nun bekleme salonu)
			ball(fd, r * 0.075, Vector3(0, y + r * 0.01, z + r * 0.02), c, Vector3(0.95, 0.75, 0.45), false)
		"walrus":
			ball(fd, r * 0.2 * bg, Vector3(0, y - r * 0.03, z), c, Vector3(1.5, 0.55, 0.45), false)
		"pencil":
			for sx: int in [-1, 1]:
				var p := capsule(fd, r * 0.018, r * 0.24, Vector3(sx * r * 0.12, y + r * 0.01, z + r * 0.03), c, Vector3(0, 0, 90 + sx * 8), -1.0, false)
				p.scale = Vector3(1, 1, 0.6)
		"chevron":
			for sx: int in [-1, 1]:
				var m := capsule(fd, r * 0.065 * bg, r * 0.3 * bg, Vector3(sx * r * 0.14, y, z + r * 0.01), c, Vector3(0, 0, 90 + sx * 10), r * 0.045 * bg, false)
				m.scale = Vector3(1, 1, 0.55)
		_:
			# Kıvrık: ortadan iki yana incelip ucu hafifçe kalkan, yassı bıyık
			for sx: int in [-1, 1]:
				var m := capsule(fd, r * 0.055 * bg, r * 0.36 * bg, Vector3(sx * r * 0.17 * minf(bg, 1.2), y - r * 0.01, z), c, Vector3(0, 0, 90 + sx * 14), r * 0.028 * bg, false)
				m.scale = Vector3(1, 1, 0.55)
				ball(fd, r * 0.028 * bg, Vector3(sx * r * 0.34 * minf(bg, 1.25), y + r * 0.04, z - r * 0.08), c, Vector3.ONE, false)


## Sakal: dolu ("full"), keçi ("goatee"), kısa ("short"). Çene ve yanakları örter, ağzın altından başlar.
static func beard(head: Node3D, c: Color, r := 0.2, style := "full") -> void:
	match style:
		"goatee":
			ball(head, r * 0.22, Vector3(0, -r * 0.88, r * 0.62), c, Vector3(0.9, 1.25, 0.75))
		"short":
			ball(head, r * 0.82, Vector3(0, -r * 0.48, r * 0.12), c, Vector3(1.0, 0.8, 1.0))
		_:
			ball(head, r * 0.66, Vector3(0, -r * 0.74, r * 0.34), c, Vector3(1.05, 0.95, 0.78))


## Şapka altından görünen saç: ense ve favoriler (fes, fötr, külah; kafa kel görünmesin).
static func hair_under_hat(head: Node3D, c: Color, r := 0.2, hs := Vector3.ZERO) -> void:
	if hs != Vector3.ZERO:
		# Şapkanın altında kafanın tepesini örten saç: fes, kavuk ya da börk kenarından deri değil saç görünür
		# (eskiden yalnız ense ve favoriler vardı; şapkalılar kel görünüyordu)
		_ell(head, Vector3(0, r * hs.y * 0.22, -r * hs.z * 0.12), Vector3(r * hs.x * 1.06, r * hs.y * 0.82, r * hs.z * 1.03), c)
	# Ense: kafanın arkasından taşan saç (yandan ve önden kenarı görünür)
	ball(head, r * 1.05, Vector3(0, r * 0.12, -r * 0.14), c, Vector3(1.03, 0.62, 0.95))
	for sx: int in [-1, 1]:
		# Favori: kulağın önünde, şapka kenarından aşağı
		ball(head, r * 0.24, Vector3(sx * r * 0.88, r * 0.28, r * 0.3), c, Vector3(0.55, 1.1, 0.9), false)


## Saç tipleri (şapkasız başlar). Kafa elipsoidinin (r · hs) üstünü tam örten bir kep üzerine kurulur: kepin önü
## alında kafanın içinde kalır, saç çizgisi kaşların üstünde belirir (eski kep kafanın tepesine yetişmiyordu: herkes
## tepeden kel görünüyordu). "bald" gerçekten keldir: yalnız ense ve yanlarda saç.
const HAIR_STYLES := ["short", "swept", "curly", "receding", "bald", "quiff", "long", "buzz", "bun", "wavy"]
const HAIR_COLORS := [Color("1a1614"), Color("2a1d16"), Color("3a2a1e"), Color("4a3222"), Color("5a3a1e"), Color("6a3a22"),
	Color("7a3a1a"), Color("a8864a"), Color("7a7470"), Color("b4b0a8")]


## Rastgele (tohumlu) saç: tip ve renk. Kadınlarda kel ve dökük yok; yaşlı yüzlerde (kırışık) kır saç ve dökük daha sık.
static func random_hair(seed: int, woman := false, old := false) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 2654435761 + 97
	var styles: Array
	var w: Array
	if woman:
		styles = ["long", "bun", "wavy", "curly", "swept"]
		w = [34, 30, 18, 10, 8]
	else:
		styles = ["short", "swept", "curly", "receding", "bald", "quiff", "long", "buzz", "wavy"]
		w = [26, 15, 11, 11 if not old else 22, 10 if not old else 24, 8, 4, 9, 6]
	var style: String = styles[_pick(rng, w)]
	var ci: int
	if old or rng.randf() < 0.08:
		ci = 8 + rng.randi() % 2
	else:
		ci = _pick(rng, [18, 20, 24, 14, 10, 7, 3, 3])
	var c: Color = HAIR_COLORS[ci]
	# Aynı renk ailesinde küçük ton farkı (kalabalıkta birebir aynı renk olmasın)
	c = c.lightened(rng.randf_range(0.0, 0.08)) if rng.randf() < 0.5 else c.darkened(rng.randf_range(0.0, 0.08))
	return {"style": style, "color": c}


static func _pick(rng: RandomNumberGenerator, weights: Array) -> int:
	var total := 0.0
	for x in weights:
		total += float(x)
	var v := rng.randf() * total
	for i in weights.size():
		v -= float(weights[i])
		if v <= 0.0:
			return i
	return weights.size() - 1


## Saçı kurar. hs: yüz tanımındaki kafa ölçeği (face spec "head").
static func hair(head: Node3D, c: Color, style: String, hs := Vector3(1.0, 1.06, 0.98), r := 0.2) -> void:
	var H := r * hs.y
	var W := r * hs.x
	var D := r * hs.z
	var dark := c.darkened(0.12)
	match style:
		"bald":
			# Tepe açık: ense ve kulak üstlerinde kalan saç
			_ell(head, Vector3(0, H * 0.02, -D * 0.22), Vector3(W * 1.05, H * 0.56, D * 0.9), c)
		"receding":
			_ell(head, Vector3(0, H * 0.22, -D * 0.3), Vector3(W * 1.05, H * 0.84, D * 0.92), c)
		"buzz":
			_ell(head, Vector3(0, H * 0.18, -D * 0.1), Vector3(W * 1.03, H * 0.86, D * 1.0), c)
		_:
			_ell(head, Vector3(0, H * 0.25, -D * 0.12), Vector3(W * 1.07, H * 0.83, D * 1.03), c)
	match style:
		"swept":
			# Yana taranmış perçem
			ball(head, 1.0, Vector3(W * 0.28, H * 0.78, D * 0.5), c, Vector3(W * 0.62, H * 0.24, D * 0.42), false)
			ball(head, 1.0, Vector3(-W * 0.35, H * 0.86, D * 0.25), dark, Vector3(W * 0.5, H * 0.2, D * 0.5), false)
		"curly":
			var k := 0
			for ring: float in [0.0, 0.55, 0.85]:
				var n := 1 if ring == 0.0 else (6 if ring < 0.8 else 8)
				for i in n:
					var a := TAU * (i + 0.5 * k) / float(n)
					var p := Vector3(sin(a) * W * ring * 0.95, H * (1.02 - ring * 0.42), cos(a) * D * ring * 0.9 - D * 0.1)
					if p.z > D * 0.55 and p.y < H * 0.75:
						continue
					ball(head, r * 0.26, p, c if (i + k) % 2 == 0 else dark, Vector3.ONE, false)
				k += 1
		"messy":
			# Yataktan kalkmış saç: kafa çevresinde farklı yönlere dikilmiş tutamlar
			for i in 9:
				var a := TAU * (i + 0.37) / 9.0
				var up := 0.55 + 0.35 * sin(i * 2.3)
				var q := Vector3(sin(a) * W * 0.78, H * (0.55 + 0.4 * up), cos(a) * D * 0.62 - D * 0.1)
				ball(head, r * 0.2, q, c if i % 2 == 0 else dark, Vector3(0.8, 1.7, 0.8), false).rotation_degrees = Vector3(cos(a) * 55.0, 0, -sin(a) * 55.0)
			ball(head, 1.0, Vector3(W * 0.2, H * 0.92, D * 0.45), c, Vector3(W * 0.55, H * 0.22, D * 0.35), false)
		"quiff":
			# Önde kabarık kâkül
			ball(head, 1.0, Vector3(0, H * 0.98, D * 0.32), c, Vector3(W * 0.72, H * 0.32, D * 0.6), false)
		"wavy":
			for i in 5:
				var a := -1.1 + i * 0.55
				ball(head, 1.0, Vector3(sin(a) * W * 0.8, H * 0.7, cos(a) * D * 0.25 - D * 0.35), dark if i % 2 == 0 else c,
					Vector3(W * 0.36, H * 0.3, D * 0.4), false)
			ball(head, 1.0, Vector3(0, -H * 0.05, -D * 0.62), c, Vector3(W * 0.95, H * 0.62, D * 0.42), false)
		"long":
			# Omuza dökülen saç: ense ve iki yan
			ball(head, 1.0, Vector3(0, -H * 0.45, -D * 0.55), c, Vector3(W * 1.0, H * 0.95, D * 0.45), false)
			for sx: int in [-1, 1]:
				ball(head, 1.0, Vector3(sx * W * 0.86, -H * 0.2, -D * 0.12), c, Vector3(W * 0.28, H * 0.75, D * 0.62), false)
		"bun":
			ball(head, r * 0.42, Vector3(0, H * 0.72, -D * 0.72), dark, Vector3.ONE, false)
	# Favoriler (kısa saçlarda kulağın önünde)
	if style in ["short", "swept", "receding", "buzz", "bald", "quiff", "curly"]:
		for sx: int in [-1, 1]:
			ball(head, r * 0.17, Vector3(sx * W * 0.9, H * 0.12, D * 0.22), c, Vector3(0.5, 1.15, 0.8), false)


## Birim küre, yarıçapları doğrudan ölçekle (dış hatlı: saç kütlesi karikatür çizgisini alır).
static func _ell(parent: Node3D, pos: Vector3, radii: Vector3, c: Color) -> void:
	_mi(parent, _sphere(1.0), pos, c, Vector3.ZERO, radii, true)


## Saç: kafanın üstünü ve arkasını saran kep, favoriler.
static func hair_cap(head: Node3D, c: Color, r := 0.2, volume := 1.0) -> void:
	ball(head, r * 1.04, Vector3(0, r * 0.18, -r * 0.1), c, Vector3(1.0, 0.72 * volume, 1.0))
	for sx: int in [-1, 1]:
		ball(head, r * 0.18, Vector3(sx * r * 0.9, r * 0.15, r * 0.25), c, Vector3(0.5, 1.2, 0.8), false)


# ---------------------------------------------------------------- birleştirme (performans)

static var _vc: Dictionary = {}

## Köşe renkli ortak karakter malzemesi (birleştirilmiş parçalar tek çizimde).
const Kumas := preload("res://scripts/npc/kumas.gd")

static func vc_mat(outline: bool) -> StandardMaterial3D:
	var key := "%s|%s" % [outline, Props.outlines]
	if _vc.has(key):
		return _vc[key]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.roughness = 0.78
	m.metallic_specular = 0.25
	m.rim_enabled = true
	m.rim = 0.22
	m.rim_tint = 0.5
	# Karakterler gölge almaz (kendileri gölge düşürür): şapka, kavuk ya da çadır gölgesinde yüzler kararmasın
	m.disable_receive_shadows = true
	if outline and Props.outlines:
		m.next_pass = _outline()
	_vc[key] = m
	return m


## TEMBEL KUKLA (hız): kişi kadro modelini giyince altındaki eski kukla gizlenir ve hiç görülmez. Eskiden yine de her
## kişide 90 parçası ekran kartına yüklenip birleştiriliyordu (kişi başına ~17 ms: şehre yaklaşırken her kişide takılma).
## Artık parçalar yalnız kayda yazılır; birleşik ağ, kukla GERÇEKTEN görünecekse çizimden hemen önce pişer (modeli olmayan
## kişi, modeli geri alınan sahne): çizilen her karede görüntü eskisiyle aynıdır. Görünmeyen kuklanın köşelerini okuyacak
## olan önce CharKit.tam(kişi) çağırır. TEMBELKUKLA0=1: eskisi; başsız koşuda da eskisi.
static var tembel := not OS.has_environment("TEMBELKUKLA0") and DisplayServer.get_name() != "headless"
static var hayalet := false      # kişi kuruluyor: parçalar kayda (kukla_basla … bake)
static var _hy := {}             # MeshInstance3D -> [ağ, renk, kontur]
static var _tb := {}             # görünürse pişecek ağların kimlikleri
static var _tb_bagli := false
## Bunun altında duran görülmez: kalabalık figürü (birlik_figur.gd) dünyanın 900 m altında, birkaç karede kurulur. Kuklası daha modelini giymeden
## bir kare "görünür" kalıp boşuna pişiyordu (oyun sürerken kişi başına 18-23 ms)
const PISIRME_YERI := -500.0
static var _tb_yer: ArrayMesh    # pişmemiş ağın yerini tutan boş ağ
static var bake_us := 0          # ölçüm: birleştirmeye giden toplam süre (tests/_cevre/kisi_kur_olc.gd)


## Person, Soldier, Hikmet: ilk parçadan önce
static func kukla_basla() -> void:
	_hy.clear()
	hayalet = tembel


static func _modelli(root: Node3D) -> bool:
	var gd = load("res://scripts/npc/g_deri.gd")
	return gd.acik() and gd.kapali <= 0 and not root.has_meta("gderi_yok") and not (root.has_meta("portrait_double") and not root.has_meta("gderi_portre"))


## Pişmemiş kukla ağlarını şimdi pişirir (n: kişi ya da altındaki bir düğüm)
static func tam(n: Node) -> void:
	for c in n.find_children("*", "MeshInstance3D", true, false):
		if c.has_meta("tembel"):
			_pisir(c)


static func _tb_gor(id: int) -> void:
	_tb[id] = true


static func _tb_cizimden_once() -> void:
	if _tb.is_empty() or (Engine.get_main_loop() as SceneTree).root.disable_3d:
		return
	for id: int in _tb.keys():
		var o := instance_from_id(id) as MeshInstance3D
		if o != null and o.has_meta("tembel") and o.is_visible_in_tree():
			if o.global_position.y < PISIRME_YERI:      # yukarı alınırsa o karede pişer
				continue
			_pisir(o)
		_tb.erase(id)


## Karakteri kuruldu kurulalı birleştirir: her hareketli düğümün (pivots) altındaki sabit parçalar tek bir
## köşe renkli ağa dönüşür. keep: ayrı kalacak (canlandırılan) parçalar. no_outline: dış hatsız düğümler (göz, kaş).
static func bake(root: Node3D, pivots: Array, keep: Array = [], no_outline: Array = []) -> void:
	var bake_t := Time.get_ticks_usec()
	var bekle := hayalet and _modelli(root)
	# Yüz ayrıntıları (burun, dudak, bıyık, kırışık): kafayla aynı ağa girerse her birinin çevresine dış hat çizilir;
	# ayrı ve dış hatsız pişirilir (kafayla birlikte döner, çünkü kafanın çocuğudur)
	pivots = pivots.duplicate()
	no_outline = no_outline.duplicate()
	for fd in root.find_children("FaceDetail", "Node3D", true, false):
		pivots.append(fd)
		no_outline.append(fd)
	# El ve ayak bilekleri ayrı döner: kendi ağlarına pişirilir
	for nm in ["Wrist", "Ankle"]:
		for j in root.find_children(nm, "Node3D", true, false):
			pivots.append(j)
	# Pişirilen parçaların boşalan kapları (capsule düğümleri): ağaçta kalırsa her harekette dönüşüm yayılımı onlardan da
	# geçer (şehirde onlarca kişi: kişi başına ~18 boş düğüm). Yalnız içinden parça alınmış kaplar silinir; baştan boş
	# duran çapa düğümlerine dokunulmaz.
	var emptied := {}
	for p in pivots:
		if p == null or not is_instance_valid(p):
			continue
		var list: Array = []
		_collect(p, p, pivots, keep, list)
		if list.size() < 2:
			continue
		for mi: MeshInstance3D in list:
			if mi.get_parent() != p:
				emptied[mi.get_parent()] = p
		var kayit := []      # [ağ, eklem uzayındaki yeri, renk, kumaş (h, kip) kaydı ya da null]
		var kumas := false
		var ters := (p as Node3D).global_transform.affine_inverse()
		for mi: MeshInstance3D in list:
			var m := mi.material_override as StandardMaterial3D
			var hy: Array = _hy.get(mi, [])
			var c := m.albedo_color if m else (hy[1] as Color if not hy.is_empty() else Color.WHITE)
			var km: Variant = mi.get_meta("kumas") if mi.has_meta("kumas") else null
			kumas = kumas or km != null
			kayit.append([hy[0] if mi.mesh == null else mi.mesh, ters * mi.global_transform, c, km])
			_hy.erase(mi)
			mi.get_parent().remove_child(mi)
			mi.queue_free()
		var out := MeshInstance3D.new()
		out.name = "Baked"
		out.lod_bias = LOD_BIAS
		out.set_meta("tembel", kayit)
		if bekle:
			if _tb_yer == null:
				_tb_yer = ArrayMesh.new()
			out.mesh = _tb_yer
			_tb[out.get_instance_id()] = true
			out.visibility_changed.connect(_tb_gor.bind(out.get_instance_id()))
		else:
			_pisir(out)
		out.material_override = Kumas.malzeme(not (p in no_outline)) if kumas else vc_mat(not (p in no_outline))
		if kumas:
			out.set_meta("kumas_baked", true)
			out.extra_cull_margin = 0.4      # bükülen etek ağın sınır kutusundan taşar
		(p as Node3D).add_child(out)
	# Birleşmeyen parçalar (ağız, tek parçalı eklem): ağları ve malzemeleri şimdi takılır
	hayalet = false
	for mi: Variant in _hy:
		if is_instance_valid(mi):
			var e: Array = _hy[mi]
			if mi.mesh == null:
				mi.mesh = e[0]
			if mi.material_override == null:
				mi.material_override = mat(e[1], e[2])
	_hy.clear()
	if bekle and not _tb_bagli:
		_tb_bagli = true
		RenderingServer.frame_pre_draw.connect(_tb_cizimden_once)
	var more := true
	while more:
		more = false
		for c: Node in emptied.keys():
			if not is_instance_valid(c) or c.is_queued_for_deletion():
				emptied.erase(c)
				continue
			if c.get_child_count() > 0 or c.get_class() != "Node3D" or c.get_script() != null or c in pivots or c in keep:
				continue
			var par := c.get_parent()
			var piv: Node = emptied[c]
			emptied.erase(c)
			par.remove_child(c)
			c.queue_free()
			# Üst kap da boşaldıysa o da gider (pivota kadar)
			if par != piv and par.get_class() == "Node3D":
				emptied[par] = piv
			more = true
	bake_us += Time.get_ticks_usec() - bake_t


## Kayıttaki parçaları tek köşe renkli ağa birleştirir
static func _pisir(out: MeshInstance3D) -> void:
	var kayit: Array = out.get_meta("tembel")
	out.remove_meta("tembel")
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	# Giysi kumaşı (scripts/npc/kumas.gd): işaretli parçaların köşelerine UV (h, kip); öteki köşeler (0, 0)
	var uvs := PackedVector2Array()
	var kumas := false
	for e: Array in kayit:
		var ag: Mesh = e[0]
		var xf: Transform3D = e[1]
		var c: Color = e[2]
		var nb := xf.basis.inverse().transposed()
		# Eşit ölçekte (kürenin kendisi basık değilse) normal dönüşümü dönmedir: köşeler, normaller ve renk motorun
		# toplu işlemleriyle (GDScript döngüsü yalnız basık parçaların normallerinde ve indekslerde)
		var sx := xf.basis.x.length()
		var uni := absf(xf.basis.y.length() - sx) < sx * 0.001 and absf(xf.basis.z.length() - sx) < sx * 0.001
		for si in ag.get_surface_count():
			var arr := ag.surface_get_arrays(si)
			# yük altında yarım yüklenmiş kaynakta yüzey dizisi boş gelebilir (QA: tam136, tam139)
			if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var base := verts.size()
			var tv := xf * v
			verts.append_array(tv)
			if e[3] != null:
				uvs.append_array(Kumas.uv_k(e[3], tv))
				kumas = true
			else:
				var zu := PackedVector2Array()
				zu.resize(v.size())
				uvs.append_array(zu)
			if n.size() == v.size() and uni:
				norms.append_array(Transform3D(xf.basis / sx, Vector3.ZERO) * n)
			else:
				for k in v.size():
					norms.append((nb * n[k]).normalized() if n.size() > k else Vector3.UP)
			var cc := PackedColorArray()
			cc.resize(v.size())
			cc.fill(c)
			cols.append_array(cc)
			if ix.is_empty():
				for k in v.size():
					idx.append(base + k)
			else:
				for k in ix:
					idx.append(base + k)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	if kumas:
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	_lod_assign(out, arrays)


## Ayrıntı katmanları (LOD): pişirilen ağ uzaklaştıkça daha az üçgenle çizilir (Crowd figürüyle aynı ayar). Godot katmanı
## ekranda ~1 pikselden küçük sapmaya göre seçer; LOD_BIAS bu uzaklığı 12 kat uzatır: 6 m'ye kadar hep tam ağ (konuşma
## mesafesinde kare birebir aynı), 12 m'de ~%5, 40 m'de ~%45, 70 m'de ~%64 daha az üçgen. Gölge geçişi de aynı katmanı
## kullanır (land-walls sahnelerinde gölgedeki üçgenlerin çoğu karakterlerdi). lods = false: hiç katman yok.
## Katman üretimi pahalı (~10 ms / parça; bir bölümde 700-900 ayrı biçim): bölüm açılışını uzatmasın diye
##  · katmanlar biçime (köşe yeri + indeks) bağlı, renge değil: aynı biçimli parça bir kez hesaplanır (bellek önbelleği),
##  · user://charkit_lod altına yazılır, sonraki açılışta diskten okunur,
##  · önbellekte yoksa parça önce katmansız (tam ağ, aynı görüntü) konur, katmanlar arka iş parçacığında üretilip
##    hazır olunca ağ değiştirilir.
## Başsız koşuda (çizim yok) üretilmez.
static var lods := true
const LOD_BIAS := 12.0
const LOD_MIN_TRIS := 64
const LOD_VERSION := 1
const KodImza := preload("res://scripts/veri/kod_imza.gd")
const LOD_DIR := "user://charkit_lod"
static var _lod_cache := {}      # biçim anahtarı -> {edge_length: indeksler}
static var _lod_wait := {}       # biçim anahtarı -> [[weakref(MeshInstance3D), arrays], ...] (katman bekleyenler)
static var _lod_queue: Array = []        # üretilecek [anahtar, arrays] (iş parçacığı sırayla alır; _lod_mx ile)
static var _lod_done := {}       # anahtar -> üretilen katmanlar (iş parçacığı yazar; _lod_mx ile)
static var _lod_hazir := {}      # ana iş parçacığında takılmayı bekleyenler
const LOD_US := 3000             # kare başına takma payı (perde altında on katı)
static var _lod_worker := -1     # WorkerThreadPool görevi (kuyruk boşalana dek çalışır)
static var _lod_mx: Mutex
static var _lod_pumping := false
static var lod_stats := [0, 0, 0, 0]  # [bellekten, diskten, arka planda üretilen, katmansız]


static func _plain(arrays: Array, lod := {}) -> ArrayMesh:
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], lod)
	return am


static func _lod_assign(mi: MeshInstance3D, arrays: Array) -> void:
	var ix: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if not lods or ix.size() < LOD_MIN_TRIS * 3 or DisplayServer.get_name() == "headless":
		lod_stats[3] += 1
		mi.mesh = _plain(arrays)
		return
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var key := "%d|%d|%d|%d|%d" % [LOD_VERSION, verts.size(), ix.size(), hash(verts), hash(ix)]
	if _lod_cache.has(key):
		lod_stats[0] += 1
		mi.mesh = _plain(arrays, _lod_cache[key])
		return
	var path := KodImza.oku_yolu(LOD_DIR.path_join(key.md5_text() + ".lod"))
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		var d = f.get_var() if f else null
		if d is Dictionary:
			_lod_cache[key] = d
			lod_stats[1] += 1
			mi.mesh = _plain(arrays, d)
			return
	# Önce tam ağ (görüntü aynı); katmanlar gelince ağ değişir
	mi.mesh = _plain(arrays)
	if _lod_mx == null:
		_lod_mx = Mutex.new()
	if not _lod_wait.has(key):
		_lod_wait[key] = []
		_lod_mx.lock()
		_lod_queue.append([key, arrays])
		_lod_mx.unlock()
	(_lod_wait[key] as Array).append([weakref(mi), arrays])
	if not _lod_pumping:
		_lod_pumping = true
		(Engine.get_main_loop() as SceneTree).process_frame.connect(_lod_pump)


## İş parçacığında: kuyruk boşalana dek biçimden katman üretir (sahne ağacına ve çiziciye dokunmaz)
static func _lod_work() -> void:
	while true:
		_lod_mx.lock()
		var job: Array = _lod_queue.pop_front() if not _lod_queue.is_empty() else []
		_lod_mx.unlock()
		if job.is_empty():
			return
		var arrays: Array = job[1]
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
		im.generate_lods(25.0, 60.0, [])
		var lod := {}
		# Köşeler değiştiyse (beklenmez) indeksler bizim köşelerimize uymaz: katmansız kalır
		if (im.get_surface_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() == (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			for l in im.get_surface_lod_count(0):
				lod[im.get_surface_lod_size(0, l)] = im.get_surface_lod_indices(0, l)
		if not lod.is_empty():      # diske burada yazılır: ana iş parçacığında yüzlerce dosya ilk açılışı saniyelerce donduruyordu
			DirAccess.make_dir_recursive_absolute(LOD_DIR)
			var path := LOD_DIR.path_join((job[0] as String).md5_text() + ".lod")
			# Önce geçici dosyaya, sonra yerine (aynı anda koşan iki oyun yarım dosya okumasın)
			var tmp := path + ".%d.tmp" % OS.get_process_id()
			var f := FileAccess.open(tmp, FileAccess.WRITE)
			if f:
				f.store_var(lod)
				f.close()
				DirAccess.rename_absolute(tmp, path)
		_lod_mx.lock()
		_lod_done[job[0]] = lod
		_lod_mx.unlock()


## Her kare (ana iş parçacığı): biten katmanlar bekleyen parçalara süre payı kadar takılır; iş parçacığı gerekirse başlar
static func _lod_pump() -> void:
	_lod_mx.lock()
	_lod_hazir.merge(_lod_done, true)
	_lod_done = {}
	var queued := not _lod_queue.is_empty()
	_lod_mx.unlock()
	var son := Time.get_ticks_usec() + LOD_US * (10 if LoadingScreen.current != null else 1)
	for key: String in _lod_hazir.keys():
		if Time.get_ticks_usec() > son:
			break
		var lod: Dictionary = _lod_hazir[key]
		_lod_hazir.erase(key)
		_lod_cache[key] = lod
		lod_stats[2] += 1
		for it: Array in _lod_wait.get(key, []):
			var mi = (it[0] as WeakRef).get_ref()
			if mi is MeshInstance3D and not lod.is_empty():
				(mi as MeshInstance3D).mesh = _plain(it[1], lod)
		_lod_wait.erase(key)
	if _lod_worker >= 0 and WorkerThreadPool.is_task_completed(_lod_worker):
		Bekle.gorev(_lod_worker)
		_lod_worker = -1
	if _lod_worker < 0 and queued:
		_lod_worker = WorkerThreadPool.add_task(_lod_work, false, "CharKit LOD")
	elif _lod_worker < 0 and _lod_hazir.is_empty():
		_lod_mx.lock()
		var idle := _lod_queue.is_empty() and _lod_done.is_empty()
		_lod_mx.unlock()
		if idle:
			(Engine.get_main_loop() as SceneTree).process_frame.disconnect(_lod_pump)
			_lod_pumping = false


static func _collect(pivot: Node, n: Node, pivots: Array, keep: Array, out: Array) -> void:
	for c in n.get_children():
		if c in pivots or c in keep:
			continue
		if c.has_meta("esya_tur"):      # eldeki modelli eşya bebeğin ağına katılmaz: bebek gizlenince o da kayboluyordu (2'nin yağ kovası)
			continue
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			var m := mi.material_override as StandardMaterial3D
			# Dokulu, saydam ya da ışıyan parçalar kendi malzemesiyle kalır
			if (mi.mesh or _hy.has(mi)) and (m == null or (m.albedo_texture == null and m.albedo_color.a >= 1.0 and not m.emission_enabled)):
				out.append(mi)
		if c is Node3D and not (c is CollisionObject3D) and c.get_child_count() > 0:
			_collect(pivot, c, pivots, keep, out)


# ---------------------------------------------------------------- pijama, kravat

const PJ_BLUE := Color("a8c0df")       # soluk mavi pijama
const PJ_STRIPE := Color("f1ead6")     # krem çizgi


## Halka çizgi: uzvun çevresini saran ince, uzvun biraz üstünde kalan silindir (titremesin: yarıçap uzuvdan büyük).
static func _ring(parent: Node3D, r: float, y: float, c: Color, h := 0.02) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = SEG      # uzuvla aynı çokgen (kapsül SEG dilimli): halka yüzeyden şişip sızmaz
	cm.rings = 1
	_mi(parent, cm, Vector3(0, y, 0), c, Vector3.ZERO, Vector3.ONE, false)


## Pijama çizgileri (Person._ready, pişirmeden önce): gövde, kollar, bacaklar. Her halka uzvun o yükseklikteki yarıçapının
## 3 mm üstünde (kapsülün silindir kısmı: yükseklik aralığı ve alt/üst yarıçap); şişkin boncuk gibi durmaz, titremez de.
static func _stripe(parent: Node3D, y: float, y_lo: float, y_hi: float, r_lo: float, r_hi: float, h := 0.016) -> void:
	_ring(parent, lerpf(r_lo, r_hi, clampf((y - y_lo) / (y_hi - y_lo), 0.0, 1.0)) + 0.003, y, PJ_STRIPE, h)


static func pyjama_stripes(body: Node3D, arm_l: Node3D, elbow_l: Node3D, arm_r: Node3D, elbow_r: Node3D,
		leg_l: Node3D, knee_l: Node3D, leg_r: Node3D, knee_r: Node3D) -> void:
	var y := 0.86
	while y <= 1.16:
		_stripe(body, y, 0.81, 1.19, 0.225, 0.25, 0.02)
		y += 0.075
	for pv: Node3D in [arm_l, arm_r]:
		for yy: float in [-0.05, -0.11, -0.17]:
			_stripe(pv, yy, -0.23, -0.01, 0.0646, 0.068)
	for el: Node3D in [elbow_l, elbow_r]:
		for yy: float in [-0.04, -0.10, -0.16]:
			_stripe(el, yy, -0.21, -0.01, 0.0558, 0.0626)
	for pv: Node3D in [leg_l, leg_r]:
		for yy: float in [-0.06, -0.14, -0.22]:
			_stripe(pv, yy, -0.31, -0.02, 0.085, 0.0782)
	for kn: Node3D in [knee_l, knee_r]:
		for yy: float in [-0.04, -0.12, -0.20]:
			_stripe(kn, yy, -0.274, -0.016, 0.0748, 0.068)


## Gevşek bağlanmış kravat (pijamanın üstünde): düğüm + kıvrımlı, hafif burulmuş ince şerit ağı (düz kutu şerit değil).
## Pişirmeden sonra _body'ye eklenir. Gövde yüzeyine (z) göre durur; uç göğüsten hafif ayrılıp sallanır.
static func tie(body: Node3D, c: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "Tie"
	body.add_child(root)
	var surf := func(yy: float) -> float:
		if yy > 1.19:
			return sqrt(maxf(0.0, 0.0625 - (yy - 1.19) * (yy - 1.19)))
		return lerpf(0.225, 0.25, clampf((yy - 0.81) / 0.38, 0.0, 1.0))
	# Düğüm: kısa, geniş bir yumru (gevşek: boynun biraz altında, yan yatık)
	var knot := ball(root, 0.034, Vector3(0.006, 1.255, surf.call(1.255) + 0.005), c.darkened(0.1), Vector3(1.0, 0.85, 0.7), false)
	knot.rotation_degrees = Vector3(0, 0, 8)
	# Şerit: yukarıdan aşağı N kesit; genişlik düğümde dar, uca doğru açılır, ucu sivri
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 14
	var top_y := 1.235
	var bot_y := 0.80
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	for i in n + 1:
		var k := float(i) / float(n)
		var yy := lerpf(top_y, bot_y, k)
		var sway := sin(k * 3.1) * 0.016 + 0.006                 # gevşek: hafif yana kıvrılır
		var zz: float = surf.call(yy) + 0.008 + 0.03 * k * k      # alta doğru göğüsten ayrılır
		var w := lerpf(0.022, 0.05, smoothstep(0.0, 0.45, k)) * (1.0 - 0.92 * pow(maxf(0.0, (k - 0.86) / 0.14), 1.5))
		var tw := k * 0.55 * sin(k * 5.0)                         # burulma
		var right := Vector3(cos(tw), 0.0, -sin(tw)) * w
		var ctr := Vector3(sway, yy, zz)
		var l := ctr - right
		var r := ctr + right
		if i > 0:
			st.set_color(c)
			st.add_vertex(prev_l)
			st.add_vertex(prev_r)
			st.add_vertex(r)
			st.add_vertex(prev_l)
			st.add_vertex(r)
			st.add_vertex(l)
		prev_l = l
		prev_r = r
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "TieRibbon"
	mi.mesh = st.commit()
	var m := mat(c, false).duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	root.add_child(mi)
	return root
