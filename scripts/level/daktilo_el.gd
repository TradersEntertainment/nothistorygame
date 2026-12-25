extends Node
## DAKTİLOCUNUN ELLERİ: iki el tuşların üstünde, avuç aşağı; parmaklar sırayla inip kalkar, arada durup düşünür. (El tuşların
## üstünde havada, çenenin önünde birleşik duruyordu.) class_name YOK: preload ile
##   var d := preload("res://scripts/level/daktilo_el.gd").new();  d.kisi = p;  d.makine = Transform3D(…);  p.add_child(d)

const Ik := preload("res://scripts/level/el_ik.gd")
const PARMAK := ["Index", "Middle", "Ring", "Pinky"]

var kisi: Node3D = null
var makine := Transform3D.IDENTITY      # Koridor.daktilo'nun yeri: +z yazana bakar
var acik := 0.55                       # dirseğin yana açıklığı: kısa boyluda ön kol masanın kenarına girmesin diye artar
var _t := 0.0
var _w := 0.0
var _dt := 0.0
var _vur := {}                          # "yan ad" → basış (0…1)
var _sira := 0


func _ready() -> void:
	name = "DaktiloEl"


func _process(dt: float) -> void:
	_dt += dt
	if is_instance_valid(kisi) and kisi.is_visible_in_tree() and not RenderingServer.frame_pre_draw.is_connected(_son):
		RenderingServer.frame_pre_draw.connect(_son, CONNECT_ONE_SHOT)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_son):
		RenderingServer.frame_pre_draw.disconnect(_son)


func _son() -> void:
	var dt := minf(_dt, 0.1)
	_dt = 0.0
	if not is_instance_valid(kisi) or not kisi.is_inside_tree():
		return
	var r = kisi.get("rig")
	var gd: Node = kisi.get_node_or_null("GDeri")
	if r == null or gd == null:
		return
	# Konuşurken ya da elinde eşya varken kollar kendi jestinde
	var yazar: bool = r.activity == "write_desk" and not kisi.get("talking") and not kisi.get("chatting") and int(r.get("lock") if r.get("lock") != null else 0) == 0
	_w = move_toward(_w, 1.0 if yazar else 0.0, dt * 2.5)
	if _w <= 0.0:
		return
	_t += dt
	var w := smoothstep(0.0, 1.0, _w)
	# Vuruş: saniyede ~6 tuş, her birkaç saniyede kısa duraklama
	var s := int(_t * 6.0)
	if s != _sira:
		_sira = s
		if fposmod(_t, 6.5) < 5.2:
			var h := (s * 7919 + 104729) % 97
			_vur[("l" if (s + int(h % 5 == 0)) % 2 == 0 else "r") + PARMAK[[0, 1, 0, 2, 1, 0, 3, 1][h % 8]]] = 1.0
	for y: String in _vur:
		_vur[y] = move_toward(float(_vur[y]), 0.0, dt * 7.0)
	var on := -makine.basis.z.normalized()      # yazandan makineye
	var sag := makine.basis.x.normalized()
	for yan: String in ["l", "r"]:
		var k := Ik.kol(gd, yan)
		if k.is_empty():
			continue
		var yn := signf((Ik.omuz(k) - makine.origin).dot(sag))
		var gez := sin(_t * 0.9 + (0.0 if yan == "l" else 2.0)) * 0.012
		var bilek := makine * Vector3(yn * 0.088 + gez, 0.142 + 0.004 * sin(_t * 1.7), 0.245)
		var f := (on - sag * yn * 0.12 + Vector3.DOWN * 0.12).normalized()
		Ik.uygula(k, bilek, Vector3.DOWN + sag * yn * acik - on * 0.25, f, -sag * yn, w)
		for ad: String in PARMAK:
			var bas := sin(clampf(float(_vur.get(yan + ad, 0.0)), 0.0, 1.0) * PI)
			# Uç tuşun üstüne insin: kök eklemin açısı ucun yüksekliğinden bulunur
			var hed := makine.origin.y + 0.108 + (1.0 - bas) * 0.012
			var ac := 0.35
			for tur in 3:
				Ik.buk(k, ad, [ac, 0.45, 0.30], Vector3.DOWN, 1.0)
				var u := Ik.uc(k, ad)
				if not u.is_finite():
					break
				ac = clampf(ac + (u.y - hed) * 9.0, -0.25, 1.15)
			Ik.buk(k, ad, [ac, 0.45, 0.30], Vector3.DOWN, w)
		Ik.buk(k, "Thumb", [0.1, 0.15], (Vector3.DOWN - sag * yn * 0.6).normalized(), w)
		Ik.bitir(k)
	if _t < 1.0 and OS.get_cmdline_user_args().has("--el-olc"):
		var k := Ik.kol(gd, "l")
		print("ELOLC ", k["p"], " uc ", Ik.uc(k, "Index"), " makine ", makine.origin)
