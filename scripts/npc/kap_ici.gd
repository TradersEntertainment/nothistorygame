extends Node
## KAP İÇİNDE DURAN KİŞİ (küp, fıçı, sepet, kuyu ağzı): kabın içinde kalan alt beden çizilmez, ağzın hizasındaki giysi kabın içine sığar ve
## bacak kıpırdayınca ya da kol kalkınca savrulmaz: kumaş, kişinin o anki duruşundaki yerinde leğene ve gövdeye bağlanır.
## Gövde kabın içinde serbestçe sallanır (ölçülen ±5 cm), eller ve yenler olduğu gibi kalır. Kişinin adına bakmaz; her model, her bölüm için.
## Kurulum tek satır: preload("res://scripts/npc/kap_ici.gd").kur(kisi, {"kesim": 0.80, "agiz": 0.99, "yaricap": 0.27})   (m, kişinin kökünden)
##   kesim: altı çizilmez (kabın iç karanlığı/tabanı bunun biraz üstünde olsun)  agiz: ağzın yüksekliği  yaricap: ağızda giysiye kalan yer

const BEL := ["Waist", "Spine01"]              # bunun ve üstünün kemikleri yerinde kalır; geri kalanı (bacak, etek kemikleri) leğene bağlanır
const LEGEN := ["Pelvis", "Hip"]
const GOVDE := ["Spine01", "Waist", "Spine02"] # üst kola bağlı pelerin ucu buna bağlanır
const ON_KOL := ["Forearm", "Hand", "Thumb", "Index", "Middle", "Ring", "Pinky"]      # bunlara bağlı köşeye hiç dokunulmaz (kabın ağzını tutan el)
const HUNI := 1.0                              # ağzın üstünde giysiye kalan yer her metrede bu kadar açılır (1 = 45 derece; dik olunca kumaşta basamak oluyordu)
const BAG_Y := Vector2(0.05, 0.25)             # ağzın üstünde: kumaş bunun altında leğene ve gövdeye, üstünde kendi kemiklerine bağlı (m)
const PELERIN_R := Vector2(0.20, 0.28)         # kolun ekseninden uzaklık: altı yendir (kolla gider), üstü pelerindir (m)
const YOKLA := 1.0                             # sn: model ağını değiştirirse (oturuş, gece) yeniden uygulanır
const OTURMA := 1.5                            # sn: model kurulunca duruşun yerleşmesi beklenir
const KOL_INDI := 0.3                          # radyan: üst kol dinlenmeden (iki yana açık) bu kadar dönmeden duruş oturmuş sayılmaz
const KALCA_YAKIN := 0.06                      # m: tutunan kişinin kalçası kabın ortasından bu kadar uzak; bağlama anındaki fazlası (boşta duran ağırlığını yana verir) hesaptan çıkar
const EN_COK_BEKLE := 12                       # yoklama: duruş hiç oturmazsa (kolu gerçekten açık duran kişi) yine de uygulanır
static var _ag := {}                           # ağ kimliği | ölçüler -> kırpılmış ağ

var olcu := {}
var kirpilan := 0                              # son uygulamada atılan üçgen (denetim okur)
var _t := 0.0
var _bekledi := 0


static func kur(kisi: Node3D, o: Dictionary) -> Node:
	var n: Node = (load("res://scripts/npc/kap_ici.gd") as GDScript).new()
	n.name = "KapIci"
	n.set("olcu", o)
	kisi.add_child(n)
	return n


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	var g := get_parent().get_node_or_null("GDeri")
	if g == null or g.get("skel") == null or g.get("model") == null:
		return
	if _bekledi == 0:
		_bekledi = 1
		_t = OTURMA
		return
	_t = YOKLA
	if _bekledi < EN_COK_BEKLE and not _oturdu(g.get("skel")):
		_bekledi += 1
		return
	_bekledi = EN_COK_BEKLE
	for n in (g.get("model") as Node).find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is ArrayMesh and mi.skin != null and not (mi.has_meta("kap_ici") and mi.get_meta("kap_ici") == mi.mesh):
			_uygula(mi, g.get("skel"))


## Kumaş o anki duruşa göre bağlandığından kollar inmiş olmalı (model iki kolu açık kurulur)
func _oturdu(sk: Skeleton3D) -> bool:
	for nm: String in ["L_Upperarm", "R_Upperarm"]:
		var b := sk.find_bone(nm)
		if b >= 0 and sk.get_bone_global_pose(b).basis.get_rotation_quaternion().angle_to(sk.get_bone_global_rest(b).basis.get_rotation_quaternion()) < KOL_INDI:
			return false
	return true


func _uygula(mi: MeshInstance3D, sk: Skeleton3D) -> void:
	var key := "%d|%s" % [mi.mesh.get_instance_id(), olcu]
	if not _ag.has(key):
		_ag[key] = _kirp(mi, sk)
	var yeni: Mesh = _ag[key]
	if yeni == null:
		mi.set_meta("kap_ici", mi.mesh)      # kabın içinde köşesi yok: bir daha bakılmaz
		return
	var ust: Array[Material] = []
	for si in mi.mesh.get_surface_count():
		ust.append(mi.get_surface_override_material(si))
	mi.mesh = yeni
	mi.set_meta("kap_ici", yeni)
	kirpilan = int(yeni.get_meta("atilan", 0))
	for si in mini(ust.size(), yeni.get_surface_count()):
		mi.set_surface_override_material(si, ust[si])


## Köşe sırası aynı kalır (g_deri köşe numarasıyla okuyor); değişen: üçgen listesi, kabın içindeki kumaşın yeri ve bağlı olduğu kemik.
## Kumaş kişinin o anki duruşundaki yerinde bırakılıp yeniden bağlanır: kolları açık dinlenme duruşunda bağlanınca kol inince sivri kanat açıyordu.
## Karışım şekilli ağ yüzün ayrı ağız yamasıdır (g_deri_yuz_yama), kaba girmez
func _kirp(mi: MeshInstance3D, sk: Skeleton3D) -> Mesh:
	var am := mi.mesh as ArrayMesh
	if am.get_blend_shape_count() > 0:
		return null
	var kesim: float = olcu["kesim"]
	var agiz: float = olcu["agiz"]
	var yari: float = olcu["yaricap"]
	var bel := -1
	for nm: String in BEL:
		bel = sk.find_bone(nm) if bel < 0 else bel
	var kok := (get_parent() as Node3D).global_transform.affine_inverse() * sk.global_transform
	var din: Array[Transform3D] = []      # bağ → dinlenmede kişinin kökünden yer
	var simdi: Array[Transform3D] = []    # bağ → şu anki duruşta
	var alt := PackedByteArray()          # bağ → 1 bacak ya da etek kemiği, 2 üst kol (belden çıkan ama başa gitmeyen dal), 3 ön kol ve el, 0 gövde
	var legen := -1
	var gov := -1
	var govde := {}                       # bel ile baş arasındaki kemikler
	var bas := sk.find_bone("Head")
	while bas >= 0:
		govde[bas] = true
		bas = sk.get_bone_parent(bas)
	for b in mi.skin.get_bind_count():
		var bi := mi.skin.get_bind_bone(b)
		if bi < 0:
			bi = sk.find_bone(mi.skin.get_bind_name(b))
		din.append(kok * sk.get_bone_global_rest(bi) * mi.skin.get_bind_pose(b) if bi >= 0 else kok)
		simdi.append(kok * sk.get_bone_global_pose(bi) * mi.skin.get_bind_pose(b) if bi >= 0 else kok)
		var ad := sk.get_bone_name(bi) if bi >= 0 else ""
		if legen < 0 and ad in LEGEN:
			legen = b
		if ad in GOVDE and (gov < 0 or ad == GOVDE[0]):
			gov = b
		var u := bi
		while u >= 0 and u != bel:
			u = sk.get_bone_parent(u)
		var kol := u >= 0 and not govde.is_empty()
		var w := bi
		while kol and w >= 0 and w != bel:
			if sk.get_bone_name(w) == "Head":
				kol = false
			w = sk.get_bone_parent(w)
		var tur := 1 if u < 0 else (2 if kol and not govde.has(bi) else 0)
		if tur == 2 and ON_KOL.any(func(x: String) -> bool: return ad.contains(x)):
			tur = 3
		alt.append(tur)
	if bel < 0 or legen < 0 or gov < 0:
		return null
	var kalca := kok * sk.get_bone_global_pose(sk.find_bone(LEGEN[0]) if sk.find_bone(LEGEN[0]) >= 0 else sk.find_bone(LEGEN[1])).origin
	var kayma := Vector2(kalca.x, kalca.z) - Vector2(kalca.x, kalca.z).limit_length(KALCA_YAKIN)
	var kollar: Array = []                # dinlenmede kol eksenleri [omuz, dirsek], [dirsek, bilek]
	for y: String in ["L_", "R_"]:
		var n3: Array = ["Upperarm", "Forearm", "Hand"].map(func(x: String) -> int: return sk.find_bone(y + x))
		for j in 2:
			if n3[j] >= 0 and n3[j + 1] >= 0:
				kollar.append([kok * sk.get_bone_global_rest(n3[j]).origin, kok * sk.get_bone_global_rest(n3[j + 1]).origin])
	var im := ImporterMesh.new()
	var atilan := 0
	for si in am.get_surface_count():
		var arr: Array = am.surface_get_arrays(si)
		if not arr[Mesh.ARRAY_INDEX] is PackedInt32Array or not arr[Mesh.ARRAY_BONES] is PackedInt32Array:
			return null
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var bpv: int = bo.size() / maxi(v.size(), 1)
		var asagi := PackedByteArray()
		asagi.resize(v.size())
		for k in v.size():
			var p := _karis(simdi, bo, we, k, bpv) * v[k]
			if p.y >= agiz + BAG_Y.y:
				continue
			var ust_kol := 0.0
			var bacak := 0.0
			var el := 0.0
			for j in bpv:
				var w := we[k * bpv + j]
				match alt[bo[k * bpv + j]]:
					1: bacak += w
					2: ust_kol += w
					3: el += w
			if el > 0.05:
				continue
			var r := 9.0                    # kolun ekseninden uzaklık (dinlenmede)
			if ust_kol > 0.0:
				var q := _karis(din, bo, we, k, bpv) * v[k]
				for e: Array in kollar:
					r = minf(r, q.distance_to(Geometry3D.get_closest_point_to_segment(q, e[0], e[1])))
			if r < PELERIN_R.x:
				continue
			asagi[k] = 1 if p.y < kesim else 0
			var alcak := 1.0 - smoothstep(agiz + BAG_Y.x, agiz + BAG_Y.y, p.y)
			var kol_pay := alcak * smoothstep(PELERIN_R.x, PELERIN_R.y, r) if ust_kol > 0.0 else 0.0
			var degisti := false
			if ust_kol * kol_pay > 0.001:
				_aktar(bo, we, k, bpv, alt, 2, kol_pay, gov)
				degisti = true
			if bacak * alcak > 0.001:
				_aktar(bo, we, k, bpv, alt, 1, alcak, legen)
				degisti = true
			var yatay := Vector2(p.x, p.z) - kayma
			var en := yari + maxf(p.y - agiz, 0.0) * HUNI
			if yatay.length() > en:
				yatay = yatay.limit_length(en) + kayma
				p.x = yatay.x
				p.z = yatay.y
				degisti = true
			if degisti:
				v[k] = _karis(simdi, bo, we, k, bpv).affine_inverse() * p
		var yx := PackedInt32Array()
		for t in range(0, ix.size() - 2, 3):
			if asagi[ix[t]] + asagi[ix[t + 1]] + asagi[ix[t + 2]] == 3:
				atilan += 1
				continue
			yx.append(ix[t])
			yx.append(ix[t + 1])
			yx.append(ix[t + 2])
		if yx.is_empty():
			return null
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_BONES] = bo
		arr[Mesh.ARRAY_WEIGHTS] = we
		arr[Mesh.ARRAY_INDEX] = yx
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, am.surface_get_material(si), "", am.surface_get_format(si) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	if atilan == 0:
		return null
	im.generate_lods(25.0, 60.0, [])
	var son := im.get_mesh()
	son.set_meta("atilan", atilan)
	return son


## Köşenin kemiklerinin ağırlıklı dönüşümü
static func _karis(bag: Array[Transform3D], bo: PackedInt32Array, we: PackedFloat32Array, k: int, bpv: int) -> Transform3D:
	var t := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)
	for j in bpv:
		var w := we[k * bpv + j]
		if w > 0.0:
			var d := bag[bo[k * bpv + j]]
			t.basis.x += d.basis.x * w
			t.basis.y += d.basis.y * w
			t.basis.z += d.basis.z * w
			t.origin += d.origin * w
	return t


## Köşenin bu türden kemiklerdeki payının oran kadarını hedef bağa geçirir (yer yoksa en küçük payın yerine), toplam 1 kalır
static func _aktar(bo: PackedInt32Array, we: PackedFloat32Array, k: int, bpv: int, alt: PackedByteArray, tur: int, oran: float, hedef: int) -> void:
	var pay := 0.0
	var yer := -1
	var az := 0
	for j in bpv:
		var i := k * bpv + j
		if we[i] > 0.0 and alt[bo[i]] == tur:
			pay += we[i] * oran
			we[i] *= 1.0 - oran
		if bo[i] == hedef and we[i] > 0.0:
			yer = j
		if we[i] < we[k * bpv + az]:
			az = j
	if yer < 0:
		yer = az
		we[k * bpv + yer] = 0.0
		bo[k * bpv + yer] = hedef
	we[k * bpv + yer] += pay
	var top := 0.0
	for j in bpv:
		top += we[k * bpv + j]
	for j in bpv:
		we[k * bpv + j] /= maxf(top, 0.0001)
