extends Node
## EL DENETİMİ (ortak parça; varsayılan KAPALI, ELDENET=1 açar; hud.gd kurar). Oyun oynanırken oyuncuya yakın kişilerde eli, eşyayı ve gövdeyi
## ÇİZİLEN pozda ölçer, kusur bitince tek satır yazar: bölüm, kişi, iş, kaç cm, yer, kaç kare sürdü.
##   esya_uzak    eşya kişinin elinde sayılıyor ama el yüzeyine değmiyor          el_bos      el kavrama biçiminde, içinde ve yanında bir şey yok
##   kol_govde    ön kolu kendi gövdesinin (giysisinin) içinde                     el_govde    avucu ya da parmağı kendi gövdesinin içinde
##   esya_govde   elindeki eşya kendi gövdesinin içinde                            kol_komsu   kolu ya da eli yanındakinin gövdesinde
##   esya_komsu   elindeki eşya yanındakinin gövdesinde                            kisi_kisi   iki gövde iç içe
##   dirsek_ust   eli aşağıdayken dirseği omuz hizasına kalkmış (kanat gibi duran kol)
##   kisi_esya    gövdesi, kolu, bacağı bir ağın içinden geçiyor (girisim.gd)      esya_duvar  elindeki uzun eşya bir ağın içinden geçiyor
## Gövde ölçüsü modelin KENDİ giysi kesiti (GDeri._sark_profil, DirsekDisi). Bölüm, dönem, kişi koşulu yok. Kullanım: arac/el_denet.sh <bölüm…>

const GDeri := preload("res://scripts/npc/g_deri.gd")
const DD := preload("res://scripts/npc/dirsek_disi.gd")
const Kavrama := preload("res://scripts/npc/kavrama.gd")
const Ag := preload("res://scripts/npc/el_denet_ag.gd")
const ARA := 0.2              # sn: bir kişi en sık bu aralıkla ölçülür
const YAKIN := 9.0            # m: oyuncunun çevresi
const KISI := 7               # bir turda en çok kişi (en yakından)
const BITIS := 0.7            # sn: bu kadar görülmeyen kusur kapanır
const EN_KISA := 0.35         # sn: bundan kısa süren yazılmaz
const NOKTA := 700            # eşya yüzeyinden alınan nokta
## Eşikler (m)
const ESIK := {"esya_uzak": 0.03, "el_bos": 0.05, "kol_govde": 0.025, "el_govde": 0.02, "esya_govde": 0.03, "kol_komsu": 0.03, "esya_komsu": 0.03,
	"dirsek_ust": 0.0, "kisi_kisi": 0.05, "kisi_esya": 0.02, "esya_duvar": 0.05}
## Kadraj dışındaki kişi seyrek ve kaba çözülür, oyuncu da görmez: ölçülmez. ELDENETHEP=1: o da
static var HEP := OS.has_environment("ELDENETHEP")
## Kolun gövdeye bilerek değdiği işlerde eşiğe eklenen pay
const DEGEN := {"arms_folded": 0.025, "hands_behind": 0.03, "hand_in_coat": 0.06, "lie": 0.05, "sleep": 0.05, "dead": 0.08}
const KAPALI := 0.70          # parmak ucunun boğuma uzaklığı, açık parmağınkine oran: bunun altı kavrama biçimi
const PARMAK := ["Index", "Middle", "Ring", "Pinky"]

var hud: Node
var gir: Node                 # girisim.gd
var _t := 0.0
var _sn := 0.0
var _acik := {}               # anahtar → kusur
var _bulut := {}              # eşya kimliği → [imza, yerel noktalar, aralık]
var _kes := {}                # bu turun gövde bağlamları: GDeri kimliği → bağlam
var _ol := [0, 0, 0]          # tur, kişi, el


## Pencereli koşuda (oyuncu filmi) dünya ağları taranmaz: akışa takılma katmasın (kisi_esya, esya_duvar yalnız görüntüsüz koşuda ya da ELDENET=3)
var hafif := DisplayServer.get_name() != "headless" and OS.get_environment("ELDENET") != "3"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	DD.BASSIZ = true      # dirsek düzeltmesi görüntüsüz koşuda da çözülsün: çizilen poz ölçülür
	var g := load("res://scripts/ui/girisim.gd") as GDScript
	for c in get_parent().get_children():
		if c.get_script() == g:
			gir = c
	if gir == null:
		gir = g.new()
		gir.hud = hud
		get_parent().add_child.call_deferred(gir)
	if hafif and not GameState.autotest:
		gir.set_process(false)
	else:
		gir.set("gozlem", _girisim)


func _exit_tree() -> void:
	_kapat(true)
	print("ELDENET_SON bolum=%s tur=%d kisi=%d el=%d sn=%.0f" % [_bolum, _ol[0], _ol[1], _ol[2], _sn])


var _bolum := ""

var _son_olcum := {}          # GDeri kimliği → en son ölçüldüğü an

func _process(dt: float) -> void:
	_sn += dt
	_t += dt
	if _t < ARA * 0.25:
		return
	_t = 0.0
	var sc := get_tree().current_scene
	if sc:
		_bolum = String(sc.scene_file_path.get_file().get_basename()).trim_prefix("chapter")
	# Kişilerin çizilen pozu: GDeri aktarımından SONRA (pencerede frame_pre_draw, başsızda sonraki process_frame; sonradan bağlanan sonra çalışır)
	if DisplayServer.get_name() == "headless":
		get_tree().process_frame.connect(_olc, CONNECT_ONE_SHOT)
	else:
		RenderingServer.frame_pre_draw.connect(_olc, CONNECT_ONE_SHOT)


func _olc() -> void:
	if not is_inside_tree() or get_tree().paused:
		return
	var sc := get_tree().current_scene
	var pl = sc.get("player") if sc else null
	if not (pl is Node3D) or not (pl as Node3D).is_inside_tree() or not gir.is_inside_tree() or not gir._acik():
		_kapat(false)
		return
	var goz := (pl as Node3D).global_position
	var kam := get_viewport().get_camera_3d()
	if kam != null and kam.global_position.distance_to(goz) > 6.0:
		goz = kam.global_position      # sinema kamerası: bakılan yer
	var ks: Array = []
	for g in GDeri._hepsi:
		if is_instance_valid(g) and g.model != null and g.skel != null and is_instance_valid(g.kisi) and g.rig != null and gir._gorunur(g.kisi) \
				and not (g.kisi as Node3D).has_meta("corpse") and not (g.kisi as Node3D).has_meta("yigilma"):
			var d := (g.kisi as Node3D).global_position.distance_to(goz)
			if d < YAKIN and g._seyrek > 0 and (g._kadraj or HEP):
				ks.append([d, g])
	ks.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if ks.size() > KISI:
		ks.resize(KISI)
	_kes.clear()
	_ol[0] += 1
	for e: Array in ks:
		if not _sirada(e[1]):
			continue
		_ol[1] += 1
		var n := _kisi_olc(e[1], e[0], kam)
		for o: Array in ks:
			if o[1] != e[1]:
				_komsu(e, n, o[1], kam)
	_kapat(false)


## Yalnız iskeleti bu karede çözülen kişi ölçülür (seyrek çözülende eşya bir iki kare önden gider, el geride sanılırdı) ve ARA'dan sık değil
func _sirada(g) -> bool:
	var k: int = g.get_instance_id()
	if not g._guncel or _sn - float(_son_olcum.get(k, -9.0)) < ARA:
		return false
	_son_olcum[k] = _sn
	return true


## --- Kişi ------------------------------------------------------------------------------------------------------------------------

## Kişinin elleri ve eşyaları ölçülür; komşu ölçüsüne giden noktalar döner: {"kol": {yan: noktalar}, "esya": [[ad, noktalar]], "gov": noktalar}
func _kisi_olc(g, uzak: float, kam: Camera3D) -> Dictionary:
	var gx: Transform3D = (g.skel as Skeleton3D).global_transform
	var sk: Skeleton3D = g.skel
	var b := _baglam(g)
	var akt: String = g.rig.activity
	var pay := float(DEGEN.get(akt, 0.0))
	var r := {"kol": {}, "esya": [], "gov": PackedVector3Array()}
	var eller: Array = []      # [yan, avuç ortası, avuç yarı kalınlığı, [uç noktaları], ölçek]
	for z: Dictionary in g._zincir:
		if z["tur"] != "kol":
			continue
		_ol[2] += 1
		var kem: Array = z["kem"]
		var E := gx * sk.get_bone_global_pose(kem[1]).origin
		var W := gx * sk.get_bone_global_pose(kem[2]).origin
		var kb: Dictionary = z.get("kv_b", {})
		var hx := gx * sk.get_bone_global_pose(kem[2])
		var A := hx.origin + (hx.basis * (z["el_yon"] as Vector3)).normalized() * 0.07
		if kb.has("avuc_i"):
			A = gx * sk.get_bone_global_pose(kb["avuc_i"]).origin
		var uc := PackedVector3Array()
		var y := sk.get_bone_name(kem[2]).substr(0, 2)
		var kiv := 0.0
		var kn := 0
		for p: String in PARMAK:
			var i1 := sk.find_bone(y + p + "1")
			var i4 := sk.find_bone(y + p + "4")
			if i1 >= 0 and i4 >= 0:
				var u := gx * sk.get_bone_global_pose(i4).origin
				uc.append(u)
				var boy := (g._grest[i1] as Transform3D).origin.distance_to((g._grest[i4] as Transform3D).origin) * absf(gx.basis.get_scale().x)
				if boy > 0.001:
					kiv += u.distance_to(gx * sk.get_bone_global_pose(i1).origin) / boy
					kn += 1
		var bp := sk.find_bone(y + "Thumb4")
		if bp >= 0:
			uc.append(gx * sk.get_bone_global_pose(bp).origin)
		var yari := 0.012
		if not kb.is_empty():
			yari = Kavrama.avuc_yari(kb) * absf(gx.basis.get_scale().x) if Kavrama.avuc_yari(kb) * absf(gx.basis.get_scale().x) < 0.04 else 0.012
		eller.append([z["yan"], A, yari, uc, kiv / kn if kn > 0 else 1.0, z])
		(r["kol"] as Dictionary)[z["yan"]] = PackedVector3Array([E.lerp(W, 0.35), E.lerp(W, 0.7), W, A] + Array(uc))
		var yr := "ik" if z.get("ik_bu", false) else ("k1" if g._w2 <= 0.0 else "k2") + "-" + (str(z.get("dy", "yan")) if g._kare_no() - int(z.get("dy_k", -99)) < 20 else "klip")      # elin dinlenme yeri
		var S := gx * sk.get_bone_global_pose(kem[0]).origin
		var ust := E.y - (S.y - 0.09)
		if ust > 0.0 and W.y < S.y - 0.17 and not akt in ["lie", "sleep", "dead", "swim", "climb", "climb_a", "row", "fall"] and g.rig.body.global_basis.y.y > 0.8:
			_yaz("dirsek_ust", g, z["yan"], str(z.get("el_yer", "")) if z.get("el_yer") is String else "", ust, E, uzak, kam)
		if not b.is_empty():
			# Ön kol ve el kendi gövdesinde
			var d := -1.0
			var en := 0.0
			for u: float in DD.ONKOL:
				d = maxf(d, _derin(b, E.lerp(W, u)))
			d += float(b["r_" + str(z["yan"])]) * 0.6
			if d > float(ESIK["kol_govde"]) + pay:
				var on_ := PackedVector3Array()
				for u: float in DD.ONKOL:
					on_.append(E.lerp(W, u))
				d = _agla(g, d - float(b["r_" + str(z["yan"])]) * 0.6, on_) + float(b["r_" + str(z["yan"])]) * 0.6
				if d > float(ESIK["kol_govde"]) + pay:
					_yaz("kol_govde", g, z["yan"], yr, d, E.lerp(W, 0.5), uzak, kam)
			for q: Vector3 in [A] + Array(uc):
				en = maxf(en, _derin(b, q))
			if en > float(ESIK["el_govde"]) + pay and not yr.ends_with("-koyun"):      # koynundaki el bilerek kumaşın içinde
				en = _agla(g, en, PackedVector3Array([A] + Array(uc)))
				if en > float(ESIK["el_govde"]) + pay:
					var av := _agla(g, en, PackedVector3Array([A]))
					_yaz("el_govde", g, z["yan"], yr + (":avuc" if av > float(ESIK["el_govde"]) else ":parmak"), en, A, uzak, kam)
	# Gövdenin komşuya giden noktaları
	var gov := PackedVector3Array()      # sözlükteki paket dizi `as` ile kopyalanır: yerelde toplanır, sonra yazılır
	for n: String in ["Spine01", "Spine02", "L_Upperarm", "R_Upperarm", "L_Calf", "R_Calf"]:
		var i := sk.find_bone(n)
		if i >= 0:
			gov.append(gx * sk.get_bone_global_pose(i).origin)
	r["gov"] = gov
	# Elindeki eşyalar
	var es := _esyalar(g)
	if OS.get_environment("ELDENET") == "2":
		print("ELDBG %s kisi=%s skel=%s hip=%s bas=%s rigbas=%s govde=%s sol=%s elb=%s esya=%s anim=%s w2=%.2f oynat=%s" % [_ad(g), _v(g.kisi.global_position), _v(gx.origin),
			_v(gx * sk.get_bone_global_pose(g._hip_i).origin), _v(gx * sk.get_bone_global_pose(g._bas_i).origin), _v(g.rig.head.global_position), _v(g.rig.body.global_position),
			_v(eller[0][1]), _v(g.rig.elbow_l.global_position), str(es.map(func(e: Array) -> String: return "%s:%s" % [e[0], _v(e[1].global_position)])), g._anim, g._w2, _v(g.model.global_position)])
	for e: Array in es:
		var n: Node3D = e[1]
		var bl := _nokta(n)
		if (bl[1] as PackedVector3Array).is_empty():
			continue
		var dn: PackedVector3Array = n.global_transform * (bl[1] as PackedVector3Array)
		(r["esya"] as Array).append([e[0], dn, n])
		var en_yak := 1e9
		var hangi := "-"
		for h: Array in eller:
			if e[2] != "" and e[2] != h[0] and not e[3]:
				continue
			var d := _uzaklik(dn, h[1]) - float(h[2])
			if d > 0.02:
				for u: Vector3 in h[3]:
					d = minf(d, _uzaklik(dn, u) - 0.008)
			h.append(d)
			if d < en_yak:
				en_yak = d
				hangi = h[0]
		en_yak -= float(bl[2]) * 0.5
		if en_yak > float(ESIK["esya_uzak"]) and en_yak < 1e8:
			_yaz("esya_uzak", g, hangi, e[0], en_yak, n.global_position, uzak, kam)
		if not b.is_empty() and not e[4]:
			var d := _bulut_derin(b, dn, g, float(ESIK["esya_govde"]) + pay)
			if d > float(ESIK["esya_govde"]) + pay:
				_yaz("esya_govde", g, hangi, e[0], d, n.global_position, uzak, kam)
		# Uzun eşyanın iki ucu girisim.gd'ye: dünyadaki bir ağın içinden geçiyor mu
	var cz: Array = []
	for e: Array in r["esya"]:
		var ab := _uclar(e[1])
		if (ab[0] as Vector3).distance_to(ab[1]) > 0.45:
			cz.append([ab[0], ab[1], e[0]])
	g.set_meta("eldenet_uc", cz)
	# Kavrama biçiminde boş el
	for h: Array in eller:
		# Jest ve rahat el (GDeri "acik", "rahat") yarı kapalıdır, kusur değil: yalnız yumruk olanı ölçülür
		if float(h[4]) > (0.52 if str((h[5] as Dictionary).get("kv_poz", "")) in ["acik", "rahat", "sabit", ""] else KAPALI):
			continue
		var en := 1e9
		for e: Array in r["esya"]:
			en = minf(en, _uzaklik(e[1], h[1]))
			if en > 0.05:
				for u: Vector3 in h[3]:
					en = minf(en, _uzaklik(e[1], u))
		for h2: Array in eller:
			if h2 != h:
				en = minf(en, (h2[1] as Vector3).distance_to(h[1]) - 0.06)      # eli elinde
		if not b.is_empty() and _derin(b, h[1]) > -0.07:
			continue      # eli kuşağında, göğsünde, dizinde
		if en > float(ESIK["el_bos"]) and not _dunyada(h[1]):
			_yaz("el_bos", g, h[0], str((h[5] as Dictionary).get("kv_poz", "")), minf(en, 0.99), h[1], uzak, kam, float(h[4]))
	return r


## Avucun 7 cm çevresinde tutunacak bir şey var mı (korkuluk, ip, masa, araba kolu)
func _dunyada(p: Vector3) -> bool:
	if not hafif:
		return gir.yakin(p, 0.07)
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.09
	q.shape = s
	q.transform.origin = p
	return is_inside_tree() and not get_viewport().find_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Yanındaki: kolu, elindeki eşya ve gövdesi onun gövdesinde mi
func _komsu(e: Array, n: Dictionary, o, kam: Camera3D) -> void:
	var g = e[1]
	var a: Node3D = g.kisi
	var k: Node3D = o.kisi
	if a.global_position.distance_to(k.global_position) > 2.6 or a.is_ancestor_of(k) or k.is_ancestor_of(a):
		return
	var b := _baglam(o)
	if b.is_empty():
		return
	var ad := _ad(o)
	for y: String in n["kol"]:
		var d := -1.0
		var yer := Vector3.ZERO
		for p: Vector3 in n["kol"][y]:
			var q := _derin(b, p)
			if q > d:
				d = q
				yer = p
		if d > float(ESIK["kol_komsu"]):
			d = _agla(o, d, n["kol"][y])
		if d > float(ESIK["kol_komsu"]):
			_yaz("kol_komsu", g, y, ad, d, yer, e[0], kam)
	for s: Array in n["esya"]:
		var d := _bulut_derin(b, s[1], o, float(ESIK["esya_komsu"]))
		if d > float(ESIK["esya_komsu"]):
			_yaz("esya_komsu", g, "", "%s>%s" % [s[0], ad], d, (s[2] as Node3D).global_position, e[0], kam)
	if a.get_instance_id() < k.get_instance_id():
		var d := -1.0
		for p: Vector3 in n["gov"]:
			d = maxf(d, _derin(b, p))
		if d > float(ESIK["kisi_kisi"]):
			_yaz("kisi_kisi", g, "", ad, d, a.global_position.lerp(k.global_position, 0.5), e[0], kam)


## girisim.gd'nin her isabeti
func _girisim(g, parca: String, ag: Node, derin: float, nokta: Vector3) -> void:
	var tur := "esya_duvar" if parca.begins_with("alet") else "kisi_esya"
	if derin < float(ESIK[tur]):
		return
	# Görüntüsüz koşuda çoklu ağın örnek dönüşümleri boş gelir: bütün örnekler düğümün başında birikmiş görünür, isabet sahtedir
	if ag is MultiMeshInstance3D and DisplayServer.get_name() == "headless":
		return
	var kam := get_viewport().get_camera_3d()
	var d := (g.kisi as Node3D).global_position.distance_to(kam.global_position) if kam else 0.0
	if d < 14.0:
		_yaz(tur, g, "", parca, derin, nokta, d, kam, 0.0, "%s>%s" % [parca, "/".join(hud.audit_src(ag).split(">").slice(-2))])


## --- Ölçü ------------------------------------------------------------------------------------------------------------------------

## Kişinin gövde kesiti (DirsekDisi'nin ölçüsü): dünya noktasının giysinin ne kadar içinde olduğunu verir
func _baglam(g) -> Dictionary:
	var id: int = g.get_instance_id()
	if _kes.has(id):
		return _kes[id]
	var r := {}
	_kes[id] = r
	var o: Dictionary = g._sark_o if not (g._sark_o as Dictionary).is_empty() else g._sark_profil()
	if o.is_empty():
		return r
	var k: Array = DD._kesit(o)
	var cer: Array = DD._cerceve(g, o)
	if k.is_empty() or cer.is_empty():
		return r
	var ws := float(o.get("ws", 1.0))
	var w: PackedFloat32Array = k[4]
	var en := 0.0
	for x in w:
		en = maxf(en, x)
	r.merge({"k": k, "cer": cer, "ws": ws, "inv": (g.skel as Skeleton3D).global_transform.affine_inverse(), "en": en,
		"alt": -0.32 / ws if (cer[3] as Vector3).x < -0.3 / ws else 0.0, "r_l": 0.035, "r_r": 0.035})
	for z: Dictionary in g._zincir:
		if z["tur"] == "kol":
			var sol: bool = (cer[1] * (g.skel as Skeleton3D).get_bone_global_pose(z["kem"][0]).origin).y > 0.0
			r["r_" + str(z["yan"])] = float(o.get("r_%s_w" % ("L" if sol else "R"), 0.035 / ws)) * ws
	return r


## Dünya noktası giysinin kaç m içinde (artı içeride): yana, öne ve arkaya en yakın yüz
func _derin(b: Dictionary, p: Vector3) -> float:
	var s: Vector3 = (b["inv"] as Transform3D) * p
	var cer: Array = b["cer"]
	var q: Vector3 = (cer[0] as Transform3D) * s
	if q.x >= float(cer[2]):
		q = (cer[1] as Transform3D) * s
	return _derin_q(b, q) * float(b["ws"])


func _derin_q(b: Dictionary, q: Vector3) -> float:
	var y := absf(q.y)
	if y >= float(b["en"]) or q.x < float(b["alt"]):
		return -1.0
	var k: Array = b["k"]
	var i := int(floorf(q.x / float(k[5]))) - int(k[0])
	var nj := int(k[3])
	if i < 0 or i >= int(k[1]):
		return -1.0
	var j := int(floorf(q.z / float(k[6]))) - int(k[2])
	if j < 0 or j >= nj:
		return -1.0
	var w: PackedFloat32Array = k[4]
	var s := i * nj
	var g := w[s + j]
	if g <= y:
		return -1.0
	var j2 := nj - 1
	while w[s + j2] < y:
		j2 -= 1
	var j1 := 0
	while w[s + j1] < y:
		j1 += 1
	var zb := float(k[6])
	return minf(g - y, minf((j2 + 1 + int(k[2])) * zb - q.z, q.z - (j1 + int(k[2])) * zb))


## Kesitin "içeride" dediği, çizilen ağın kendisiyle doğrulanır (küçüğü alınır)
static func _agla(g, d: float, p: PackedVector3Array) -> float:
	var a := Ag.derin(g, p)
	return d if is_nan(a) else minf(d, a)


func _bulut_derin(b: Dictionary, dn: PackedVector3Array, g, esik: float) -> float:
	var ic: Array = []
	var cer: Array = b["cer"]
	var q0: PackedVector3Array = ((cer[0] as Transform3D) * (b["inv"] as Transform3D)) * dn
	var q1: PackedVector3Array = ((cer[1] as Transform3D) * (b["inv"] as Transform3D)) * dn
	var sin_ := float(cer[2])
	var en := float(b["en"])
	var d := -1.0
	for i in range(0, q0.size(), 2):
		var q := q0[i]
		if q.x >= sin_:
			q = q1[i]
		if absf(q.y) < en:
			var x := _derin_q(b, q)
			d = maxf(d, x)
			if x * float(b["ws"]) > esik:
				ic.append([x, i])
	d = d * float(b["ws"]) if d > 0.0 else -1.0
	if d <= esik:
		return d
	ic.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var p := PackedVector3Array()
	for i in range(0, ic.size(), maxi(1, ic.size() / 10)):
		p.append(dn[ic[i][1]])
	return _agla(g, d, p)


static func _uzaklik(dn: PackedVector3Array, p: Vector3) -> float:
	var d := 1e9
	for q in dn:
		d = minf(d, q.distance_squared_to(p))
	return sqrt(d)


## Nokta kümesinin birbirine en uzak iki ucu (yaklaşık)
static func _uclar(dn: PackedVector3Array) -> Array:
	var a := dn[0]
	for t in 2:
		var d := -1.0
		var u := a
		for q in dn:
			var x := q.distance_squared_to(a)
			if x > d:
				d = x
				u = q
		if t == 1:
			return [a, u]
		a = u
	return [a, a]


## Eşyanın görünen ağlarının yüzeyinden eşit aralıklı noktalar (eşyanın yerelinde): [imza, noktalar, aralık (dünya m)]
func _nokta(n: Node3D) -> Array:
	var aglar: Array = []
	var yigin: Array = [n]
	while not yigin.is_empty():
		var c: Node = yigin.pop_back()
		if c is Node3D and not (c as Node3D).visible:
			continue
		if c is MeshInstance3D and (c as MeshInstance3D).mesh != null and (c as MeshInstance3D).transparency < 0.9:
			aglar.append(c)
		yigin.append_array(c.get_children())
	var im := ""
	for m: MeshInstance3D in aglar:
		im += "%d:%d;" % [m.get_instance_id(), m.mesh.get_instance_id()]
	var id := n.get_instance_id()
	if _bulut.has(id) and _bulut[id][0] == im:
		return _bulut[id]
	var inv := n.global_transform.affine_inverse()
	var ol := absf(n.global_basis.get_scale().x)
	var us: Array = []
	var top := 0.0
	for m: MeshInstance3D in aglar:
		var f := (inv * m.global_transform) * m.mesh.get_faces()
		us.append(f)
		for i in range(0, f.size(), 3):
			top += (f[i + 1] - f[i]).cross(f[i + 2] - f[i]).length() * 0.5
	var ar := sqrt(maxf(top, 1e-8) / NOKTA)
	var r := PackedVector3Array()
	var art := 0.5
	for f: PackedVector3Array in us:
		for i in range(0, f.size(), 3):
			var al := (f[i + 1] - f[i]).cross(f[i + 2] - f[i]).length() * 0.5 / (ar * ar)
			art += al
			var m := int(art)
			art -= m
			for j in mini(m, 200):
				# düzgün dağılan iki sayı (Halton benzeri): üçgenin içi
				var u := fposmod(0.5 + 0.7548776662 * (j + 1), 1.0)
				var v := fposmod(0.5 + 0.5698402909 * (j + 1), 1.0)
				if u + v > 1.0:
					u = 1.0 - u
					v = 1.0 - v
				r.append(f[i] + (f[i + 1] - f[i]) * u + (f[i + 2] - f[i]) * v)
	_bulut[id] = [im, r, ar * ol]
	return _bulut[id]


## Kişinin elinde sayılan eşyalar: [ad, düğüm, yan ("" iki el), öbür elde de olabilir, gövdeye yaslanır]
func _esyalar(g) -> Array:
	var r: Array = []
	var rig = g.rig
	for s in 2:
		var el: Node3D = rig.elbow_l if s == 0 else rig.elbow_r
		var ust: Node3D = rig.arm_l if s == 0 else rig.arm_r
		for kok: Node3D in [el, ust]:
			if kok == null:
				continue
			for c in kok.get_children():
				if not c is Node3D or c == el or String(c.name) in ["Wrist", "Baked"] or not (c as Node3D).visible or c.has_meta("not_held") \
						or c.is_queued_for_deletion() or g._gizli.has(c):
					continue
				var kalkan: bool = c == rig.arm_shield or c.has_meta("kalkan") or String(c.name).to_lower().contains("shield")
				r.append(["kalkan" if kalkan else str(GDeri._esya_adi(c)), c, "l" if s == 0 else "r", not kalkan, c == g._koltuk_esya()])
	var y = g.kisi.get("_carried")
	if y is Node3D and is_instance_valid(y) and (y as Node3D).is_visible_in_tree() and not (y as Node3D).is_queued_for_deletion():
		r.append(["yuk_" + str((y as Node3D).get_meta("yuk_tur", y.name)), y, "", true, false])
	# İki elle kullanılan alet (kürek, süpürge, harbi) kişinin kendi çocuğudur
	var al = g.kisi.get("_tools")
	if al is Array:
		for t in al:
			if t is Node3D and is_instance_valid(t) and (t as Node3D).get_parent() == g.kisi and (t as Node3D).is_visible_in_tree():
				r.append(["alet_" + str((t as Node3D).get_meta("tool_kind", t.name)), t, "", true, false])
	var ok: Node3D = g._okuma_kitabi()
	if ok != null and ok.is_visible_in_tree():
		r.append(["okunan", ok, "", true, false])
	return r


static func _v(p: Vector3) -> String:
	return "(%.2f,%.2f,%.2f)" % [p.x, p.y, p.z]


## --- Kayıt -----------------------------------------------------------------------------------------------------------------------

func _ad(g) -> String:
	return "%s@%s" % [g.ad, str(g.kisi.get_meta("spk", g.kisi.name)).replace(" ", "_").replace("@", "")]


func _yaz(tur: String, g, yan: String, esya: String, cm: float, yer: Vector3, uzak: float, kam: Camera3D, ek := 0.0, tam := "") -> void:
	var ak: String = g.rig.activity
	var id := "%s|%d|%s|%s" % [tur, g.get_instance_id(), yan, esya]
	var kr := Engine.get_process_frames()
	if not _acik.has(id):
		_acik[id] = {"tur": tur, "kisi": _ad(g), "src": hud.audit_src(g.kisi), "is": {}, "yan": yan, "esya": esya.replace(" ", "_"), "en": 0.0, "top": 0.0, "n": 0, "kare0": kr,
			"sn0": _sn, "yer": yer, "gor": 0, "uz": uzak, "ek": ek, "dur": ""}
	var e: Dictionary = _acik[id]
	if cm > float(e["en"]):
		e["en"] = cm
		e["yer"] = yer
		if tam != "":
			e["esya"] = tam.replace(" ", "_")
		e["dur"] = "%s%s%s" % [g._anim, "+soz" if "talking" in g.kisi and g.kisi.talking else "", "+kilit" if g.rig.lock > 0 else ""]
	e["top"] += cm
	e["n"] += 1
	e["is"][ak] = int((e["is"] as Dictionary).get(ak, 0)) + 1
	e["kare1"] = kr
	e["sn1"] = _sn
	e["uz"] = minf(float(e["uz"]), uzak)
	if kam != null and kam.is_position_in_frustum(yer):
		e["gor"] += 1


func _kapat(hepsi: bool) -> void:
	for id: String in _acik.keys():
		var e: Dictionary = _acik[id]
		if not hepsi and _sn - float(e["sn1"]) < (2.0 if e["tur"] in ["kisi_esya", "esya_duvar"] else BITIS):
			continue
		_acik.erase(id)
		var sure := float(e["sn1"]) - float(e["sn0"])
		if int(e["n"]) < 2 or sure < EN_KISA:
			continue
		var ak := ""
		var c := 0
		for a: String in e["is"]:
			if int(e["is"][a]) > c:
				c = int(e["is"][a])
				ak = a
		var y: Vector3 = e["yer"]
		print("ELDENET tur=%s bolum=%s kisi=%s is=%s el=%s esya=%s cm=%.1f ort=%.1f yer=(%.2f,%.2f,%.2f) kare=%d sn=%.1f n=%d kadraj=%d uzak=%.1f t=%.0f poz=%s ek=%.2f src=%s" % [
			e["tur"], _bolum, e["kisi"], ak if ak != "" else "-", e["yan"] if e["yan"] != "" else "-", e["esya"] if e["esya"] != "" else "-",
			float(e["en"]) * 100.0, float(e["top"]) / int(e["n"]) * 100.0, y.x, y.y, y.z, int(e["kare1"]) - int(e["kare0"]), sure, int(e["n"]),
			int(100.0 * int(e["gor"]) / int(e["n"])), float(e["uz"]), float(e["sn0"]), e["dur"], float(e["ek"]), e["src"]])
