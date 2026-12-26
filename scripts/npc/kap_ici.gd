extends Node
## KAP İÇİNDE DURAN KİŞİ (küp, fıçı, sepet, kuyu ağzı): kabın içinde kalan alt beden çizilmez, ağzın hizasındaki giysi kabın içine sığar ve
## bacak kıpırdayınca ya da kol kalkınca savrulmaz (leğene ve gövdeye bağlanır).
## Gövde kabın içinde serbestçe sallanır (ölçülen ±5 cm), eller tuttuğu yerde kalır. Kişinin adına bakmaz; her model, her bölüm için.
## Kurulum tek satır: preload("res://scripts/npc/kap_ici.gd").kur(kisi, {"kesim": 0.80, "agiz": 0.99, "yaricap": 0.27})   (m, kişinin kökünden)
##   kesim: altı çizilmez (kabın iç karanlığı/tabanı bunun biraz üstünde olsun)  agiz: ağzın yüksekliği  yaricap: ağızda giysiye kalan yer

const BEL := ["Waist", "Spine01"]              # bunun ve üstünün kemikleri yerinde kalır; geri kalanı (bacak, etek kemikleri) leğene bağlanır
const LEGEN := ["Pelvis", "Hip"]
const GECIS := 0.10                            # ağzın üstünde sıkışmanın bittiği yükseklik payı (m)
const YOKLA := 1.0                             # sn: model ağını değiştirirse (oturuş, gece) yeniden uygulanır
static var _ag := {}                           # ağ kimliği | ölçüler -> kırpılmış ağ

var olcu := {}
var kirpilan := 0                              # son uygulamada atılan üçgen (denetim okur)
var _t := 0.0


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
	_t = YOKLA
	for n in (g.get("model") as Node).find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh is ArrayMesh and mi.skin != null and not (mi.has_meta("kap_ici") and mi.get_meta("kap_ici") == mi.mesh):
			_uygula(mi, g.get("skel"))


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
	for si in mini(ust.size(), yeni.get_surface_count()):
		mi.set_surface_override_material(si, ust[si])


## Köşe sırası aynı kalır (g_deri köşe numarasıyla okuyor); değişen: üçgen listesi, kabın içindeki köşelerin yeri ve bağlı olduğu kemik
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
	var legen := -1
	var kok := (get_parent() as Node3D).global_transform.affine_inverse() * sk.global_transform
	var din: Array[Transform3D] = []      # bağ → dinlenmede kişinin kökünden yer
	var alt := PackedByteArray()          # bağ → 1 bacak ya da etek kemiği, 2 kol (belden çıkan ama başa gitmeyen dal), 0 gövde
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
		if legen < 0 and bi >= 0 and sk.get_bone_name(bi) in LEGEN:
			legen = b
		var u := bi
		while u >= 0 and u != bel:
			u = sk.get_bone_parent(u)
		var kol := u >= 0 and not govde.is_empty()
		var w := bi
		while kol and w >= 0 and w != bel:
			if sk.get_bone_name(w) == "Head":
				kol = false
			w = sk.get_bone_parent(w)
		alt.append(1 if u < 0 else (2 if kol and not govde.has(bi) else 0))
	if bel < 0 or legen < 0:
		return null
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
			var t := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)
			for j in bpv:
				var w := we[k * bpv + j]
				if w > 0.0:
					var d := din[bo[k * bpv + j]]
					t.basis.x += d.basis.x * w
					t.basis.y += d.basis.y * w
					t.basis.z += d.basis.z * w
					t.origin += d.origin * w
			var p := t * v[k]
			if p.y >= agiz + GECIS:
				continue
			asagi[k] = 1 if p.y < kesim else 0
			for j in bpv:
				if we[k * bpv + j] > 0.0 and alt[bo[k * bpv + j]] == 1:
					bo[k * bpv + j] = legen
			# Pelerinin bele inen ucu üst kola bağlı: kol kalkınca kabın dışına savruluyordu. Payı gövdeye geçer (elin, kolun kendisine dokunulmaz)
			var kol_pay := 0.0
			var hedef := -1
			for j in bpv:
				var w := we[k * bpv + j]
				if w > 0.0 and alt[bo[k * bpv + j]] == 2:
					kol_pay += w
				elif w > 0.0 and (hedef < 0 or w > we[k * bpv + hedef]):
					hedef = j
			if hedef >= 0 and kol_pay > 0.0 and kol_pay < 0.5:
				var pay := 1.0 - smoothstep(agiz, agiz + GECIS, p.y)
				for j in bpv:
					if we[k * bpv + j] > 0.0 and alt[bo[k * bpv + j]] == 2:
						we[k * bpv + hedef] += we[k * bpv + j] * pay
						we[k * bpv + j] *= 1.0 - pay
			var r := Vector2(p.x, p.z).length()
			var en := yari / maxf(1.0 - smoothstep(agiz, agiz + GECIS, p.y), 0.001)
			if r > en:
				p.x *= en / r
				p.z *= en / r
				v[k] = t.affine_inverse() * p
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
	kirpilan = atilan
	im.generate_lods(25.0, 60.0, [])
	return im.get_mesh()
