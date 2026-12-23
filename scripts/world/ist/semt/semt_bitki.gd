extends RefCounted
## Açık semtte eski kaba ağacın, çalının ve otun yerine P9 bitkisi (şehir dalgası, yazan S1). class_name YOK. Yalnız görünüş:
## tür, yer, dönüş ve gövde çarpışması eskisinin aynısıdır; ağacın boyu eski ağacın boyuna ölçeklenir.
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const Profil := preload("res://scripts/world/ist/semt/semt_profil.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
## Eski öğe → P9: [parçalar, en ince kademe]. Ağaç gibi dizilir (kademeli)
const CALI := {"cali": [["cali_a", "cali_b"], 1], "asma": [["asma_a", "asma_b"], 1]}
## Eski ot → P9 tutamı: aynı MultiMesh, yalnız ağı değişir
const OT := {"ot": "ot_a_a", "gelincik": "gelincik_a", "papatya": "papatya_a"}

static var _hazir := -1
static var _agac := {}               # eski ağ → tür (ağaç ya da çalı)
static var _ot := {}                 # eski ağ → P9 parçası
static var _boy := {}                # tür → eski boy (m)


static func _parcalar(tur: String) -> Array:
	return CALI[tur][0] if CALI.has(tur) else [tur + "_a", tur + "_b"]


static func hazir() -> bool:
	if _hazir >= 0:
		return _hazir == 1
	_hazir = 1
	for t: String in IstBitki.AGAC.keys() + CALI.keys():
		for a: String in _parcalar(t):
			if not Kit.var_mi(a):
				print("SEMTBITKI EKSIK ", a)
				_hazir = 0
	if _hazir == 0:
		return false
	for t: String in IstBitki.AGAC.keys() + CALI.keys():
		for l in (1 if CALI.has(t) else 2):
			var m := IstBitkiYama.item(t) if CALI.has(t) else IstBitki.tree_mesh(t, l)
			_agac[m] = t
			_boy[t] = m.get_aabb().end.y
		for a: String in _parcalar(t):        # yüklemede açılsın: oyunda diskten okuma takılması olmasın
			for k: int in Kit.kademeler(a):
				Kit.ag(a, k)
	for t: String in OT:
		if Kit.var_mi(OT[t]):
			_ot[IstBitkiYama.item(t)] = OT[t]
	return true


static func acik(p: Vector2) -> bool:
	return Bayrak.var_mi() and not Profil.yerde(p.x, p.y).is_empty() and hazir()


## l: [[tür, Transform3D (kok'a göre)]]; ince: en yakın kademe (0 = 25 m içinde tam ağaç)
static func diz(kok: Node3D, l: Array, ince := 0) -> void:
	var d: Array = []
	for e: Array in l:
		var t := String(e[0])
		var x: Transform3D = e[1]
		var ps := _parcalar(t)
		# çeşit 48 m'lik kareye göre: aynı karede tek ağ, çizim sayısı artmaz
		var a: String = ps[posmod(hash(Vector2i(floori(x.origin.x / 48.0), floori(x.origin.z / 48.0))) + t.hash(), ps.size())]
		var u: Array = Kit.ek(a).get("ust", [0, 0, 0])
		var ol := clampf(float(_boy[t]) / maxf(float(u[1]), 0.1), 0.6, 1.3)
		d.append([{"id": "", "semt": "", "parca": a, "k": maxi(ince, CALI[t][1] if CALI.has(t) else 0), "ton": 0.35 + 0.3 * float(posmod(hash(x.origin), 101)) / 100.0},
			Transform3D(Basis(x.basis.x * ol, x.basis.y * ol, x.basis.z * ol), x.origin)])
	if not d.is_empty():
		Kur.diz(kok, d)


## Bitki yaması (sehir.gd doku öğesi, build_patch_*): ağaçları ve otları P9 olur
static func yama(n: Node3D, lod: int) -> void:
	var l: Array = []
	for c in n.find_children("*", "MeshInstance3D", true, false):
		l.append(c)
	var bul := l.duplicate()
	var a := ayikla(n, l, IstMahalleDoku._yerel)
	for c: Node in bul:
		if not l.has(c):
			c.get_parent().remove_child(c)
			c.free()
	diz(n, a, lod)


## Akışla kurulan bir hücrenin (mahalle_doku _is_yap) düğümlerinden ağaçları ayıklar: MeshInstance listesi süzülür, MultiMesh
## ağaçlar listeye geçer, otların ağı değişir. Dönen: diz() listesi
static func ayikla(ust: Node3D, list: Array, yerel: Callable) -> Array:
	var o: Array = []
	if not hazir():
		return o
	for m: MeshInstance3D in list.duplicate():
		if _agac.has(m.mesh) and m.visible:
			o.append([_agac[m.mesh], yerel.call(m, ust)])
			list.erase(m)
	for n: MultiMeshInstance3D in ust.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := n.multimesh
		if mm == null or mm.mesh == null:
			continue
		if _agac.has(mm.mesh):
			var gx: Transform3D = yerel.call(n, ust)
			for i in mm.instance_count:
				o.append([_agac[mm.mesh], gx * mm.get_instance_transform(i)])
			n.get_parent().remove_child(n)
			n.free()
		elif _ot.has(mm.mesh):
			mm.mesh = Kit.ag(_ot[mm.mesh], 0)
			n.set_meta("birlik_yok", true)
			n.set_meta("no_bake", true)
	return o
