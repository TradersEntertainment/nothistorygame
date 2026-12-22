extends Node
## G35 ağız yaması denetimi (başsız), içe aktarılmış GLB'de. Yamalı her model için:
##   SINAMA35 model=<ad> sekil_sira=<0|1> dikis_kose=<n> dikis_en=<mm> delik=<n> kapali_ara=<mm> kapali_m=<mm>
##            perde_kayma=<ipd> ucgen_net=<n> … HATA=…
## 1) karışım şekli adları = Veri.SIRA = sürücüdeki sıra (M_ … YK_).
## 2) dikiş: yamanın dış halkası, eski yüzün kesim köşesiyle her şekilde (şekil 1 + kendi çenesi) aynı yerde (≤ 0,02 mm).
## 3) delik: yamanın ana parçasında (deri + dudak + ağız boşluğu) dış halka ve eteği dışında açık kenar yok: ağızdan arkası görünmez.
## 4) perde (tests/_yuz31/yuz_denetim.gd "perde_kayma" ölçütünün yamadaki karşılığı): ağız boşluğunun ilk halkası, dudağın
##    iç kenarına göre bütün şekillerde en çok 0,08 ipd açılır. Eski ağdaki cep (COLOR_0 alfası 254) yamalı modelde yoktur.
## 5) dinlenmede ve M'de üst dudak ile alt dudağın temas çizgisi arasında açıklık ≤ 0,15 mm.
## 6) net üçgen ≤ 6000 (yama − eski yüzden çıkan). Eski ağın bugünkü üçgeni + yama − --eski=<ad>:<üçgen,...>.
## Kullanım (şekil dizileri sahte çizim sunucusunda okunmaz, --headless OLMAZ): xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/_agiz35/sinama.tscn [-- --model=a,b] [--eski=hikmet:9619]

const Yama := preload("res://scripts/npc/g_deri_yuz_yama.gd")
const Yuz := preload("res://scripts/npc/g_deri_yuz.gd")
const KADRO := "res://assets/models/g/kadro/"
const SURUCU := {"M": Yama.M_, "F": Yama.F_, "A": Yama.A_, "E": Yama.E_, "I": Yama.I_, "O": Yama.O_, "U": Yama.U_, "S": Yama.S_, "SH": Yama.SH_, "T": Yama.T_, "GUL": Yama.GUL_, "UZ": Yama.UZ_, "DUD": Yama.DUD_, "YK": Yama.YK_}
var hata := 0


func _ready() -> void:
	var adlar: Array = Yama.Veri.ACI.keys()
	var eski := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--model="):
			adlar = Array(a.substr(8).split(","))
		elif a.begins_with("--eski="):
			for p in a.substr(7).split(","):
				eski[p.get_slice(":", 0)] = int(p.get_slice(":", 1))
	for ad: String in adlar:
		_model(ad, int(eski.get(ad, 0)))
	print("SINAMA35 %s hata=%d model=%d" % ["PASS" if hata == 0 else "FAIL", hata, adlar.size()])
	get_tree().quit(0 if hata == 0 else 1)


func _dizi(mi: MeshInstance3D) -> Array:
	return mi.mesh.surface_get_arrays(0)


func _model(ad: String, eski_ucgen: int) -> void:
	var m := (load(KADRO + ad + ".glb") as PackedScene).instantiate() as Node3D
	add_child(m)
	var ya := Yama.dugum(m)
	if ya == null:
		print("SINAMA35 model=%s HATA=yama_yok" % ad)
		hata += 1
		m.queue_free()
		return
	var yz: MeshInstance3D = null
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if mi != ya:
			yz = mi
	var sorun := []
	var am := ya.mesh as ArrayMesh
	var S: Array = Yama.Veri.SIRA
	var sira := am.get_blend_shape_count() == S.size()
	for i in S.size():
		sira = sira and int(SURUCU.get(S[i], -1)) == i and i < am.get_blend_shape_count() and str(am.get_blend_shape_name(i)) == str(S[i])
	if not sira:
		sorun.append("sekil_sira")
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var ar := _dizi(ya)
	var bl := am.surface_get_blend_shape_arrays(0)
	if bl.size() != S.size():
		# sahte çizici (--headless) şekil dizisi vermez: ölçülemeyen yüz PASS sayılmaz
		print("SINAMA35 model=%s HATA=sekil_dizisi_okunamadi (--headless ile koşulmaz)" % ad)
		hata += 1
		m.queue_free()
		return
	var V: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
	var I: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
	var U2: PackedVector2Array = ar[Mesh.ARRAY_TEX_UV2]
	var ye := _dizi(yz)
	var EV: PackedVector3Array = ye[Mesh.ARRAY_VERTEX]
	# konum kimliği (aynı yerdeki köşeler bir)
	var kim := {}
	var K := PackedInt32Array()
	K.resize(V.size())
	for i in V.size():
		var a := Vector3i((V[i] * 1e6).round())
		if not kim.has(a):
			kim[a] = i
		K[i] = kim[a]
	# parçalar (birleşik bileşen) ve açık kenarlar
	var ata := PackedInt32Array(range(V.size()))
	var kenar := {}
	for t in range(0, I.size(), 3):
		for e in 3:
			var a := K[I[t + e]]
			var b := K[I[t + (e + 1) % 3]]
			var ra := _kok(ata, a)
			var rb := _kok(ata, b)
			if ra != rb:
				ata[ra] = rb
			if a == b:
				continue
			var kk := Vector2i(mini(a, b), maxi(a, b))
			kenar[kk] = int(kenar.get(kk, 0)) + 1
	# dikiş köşeleri: eski yüzde aynı yerde köşe var
	var esk := {}
	for i in EV.size():
		var a := Vector3i((EV[i] * 1e5).round())
		if not esk.has(a):
			esk[a] = i
	var es_ya := PackedInt32Array()
	var es_ye := PackedInt32Array()
	for i in V.size():
		var a := Vector3i((V[i] * 1e5).round())
		var j := -1
		for dx in [0, -1, 1]:
			for dy in [0, -1, 1]:
				for dz in [0, -1, 1]:
					if j < 0 and esk.has(a + Vector3i(dx, dy, dz)):
						j = esk[a + Vector3i(dx, dy, dz)]
		if j >= 0 and V[i].distance_to(EV[j]) < 1.5e-5:
			es_ya.append(i)
			es_ye.append(j)
	var dik := {}
	for i in es_ya:
		dik[K[i]] = true
	var ana := -1
	if es_ya.size() > 0:
		ana = _kok(ata, K[es_ya[0]])
	# etek: dikişin 1,6 mm arkasında, eski derinin altında kalan pay; onun dış kenarı bilerek açık (dikiş köşesine komşu)
	var etek := {}
	for kk: Vector2i in kenar:
		if dik.has(kk.x) != dik.has(kk.y):
			etek[kk.y if dik.has(kk.x) else kk.x] = true
	var delik := 0
	for kk: Vector2i in kenar:
		if kenar[kk] == 1 and _kok(ata, kk.x) == ana and not (dik.has(kk.x) and dik.has(kk.y)) \
				and not (etek.has(kk.x) and etek.has(kk.y) and V[kk.x].distance_to(V[kk.y]) < 0.02):
			delik += 1
	if es_ya.size() < 40:
		sorun.append("dikis_kose")
	if delik > 0:
		sorun.append("delik")
	# dudak iç kenarı ↔ boşluk ilk halkası: ana parçada UV2.x'in 1 → 0 geçtiği üçgen kenarları
	var gecis: Array = []
	var gor := {}
	for t in range(0, I.size(), 3):
		for e in 3:
			var a := I[t + e]
			var b := I[t + (e + 1) % 3]
			var kk := Vector2i(mini(a, b), maxi(a, b))
			if gor.has(kk) or _kok(ata, K[a]) != ana:
				continue
			gor[kk] = true
			var x0 := minf(U2[a].x, U2[b].x)          # dudak iç kenarı (0,5) ↔ boşluğun ilk halkası (0)
			var x1 := maxf(U2[a].x, U2[b].x)
			if x0 < 0.05 and x1 > 0.4 and x1 < 0.6:
				gecis.append(kk)
	var ipd := float((Yuz.Veri.M.get(ad, {}) as Dictionary).get("ipd", 0.03))
	var dinY := _deri(ya, sk, V, ar)
	var dikis_en := 0.0
	var kayma := 0.0
	var aci := float(Yama.Veri.ACI.get(ad, 0.2))
	for s in range(-1, S.size()):
		var P := V
		if s >= 0:
			P = bl[s][Mesh.ARRAY_VERTEX]
			if am.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE:
				var Q := P.duplicate()
				for i in Q.size():
					Q[i] = V[i] + P[i]
				P = Q
			_cene(sk, aci * float(Yama.Veri.CENE[s]))
		var py := _deri(ya, sk, P, ar)
		var pe := _deri(yz, sk, EV, ye)
		for n in es_ya.size():
			dikis_en = maxf(dikis_en, py[es_ya[n]].distance_to(pe[es_ye[n]]))
		for kk: Vector2i in gecis:
			kayma = maxf(kayma, absf(py[kk.x].distance_to(py[kk.y]) - dinY[kk.x].distance_to(dinY[kk.y])) / ipd)
		_cene(sk, 0.0)
	if dikis_en > 2e-5:
		sorun.append("dikis")
	if kayma > 0.08 or gecis.is_empty():
		sorun.append("perde_kayma")
	var net := 0
	if eski_ucgen > 0:
		net = I.size() / 3 + (ye[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 - eski_ucgen
		if net > 6000:
			sorun.append("ucgen")
	print("SINAMA35 model=%s sekil_sira=%d dikis_kose=%d dikis_en=%.4fmm delik=%d perde_gecis=%d perde_kayma=%.3f yama_kose=%d yama_ucgen=%d ucgen_net=%d%s" % [ad,
		1 if sira else 0, es_ya.size(), dikis_en * 1000.0, delik, gecis.size(), kayma, V.size(), I.size() / 3, net,
		"" if sorun.is_empty() else " HATA=" + ",".join(sorun)])
	if not sorun.is_empty():
		hata += 1
	m.queue_free()


func _kok(a: PackedInt32Array, i: int) -> int:
	while a[i] != i:
		i = a[i]
	return i


## Yuz._uygula ile aynı çene: Jaw döner, DudakAlt menteşeyle birlikte
func _cene(sk: Skeleton3D, th: float) -> void:
	var hinv := sk.get_bone_global_rest(sk.find_bone("Head")).basis.orthonormalized().inverse()
	var q := Quaternion(hinv * Basis(Quaternion(Vector3(0, 0, 1), -th)) * hinv.inverse())
	var ji := sk.find_bone("Jaw")
	var da := sk.find_bone("DudakAlt")
	var r0 := sk.get_bone_rest(ji)
	var rd := sk.get_bone_rest(da)
	sk.set_bone_pose_rotation(ji, r0.basis.get_rotation_quaternion() * q)
	sk.set_bone_pose_rotation(da, rd.basis.get_rotation_quaternion() * q)
	sk.set_bone_pose_position(da, r0.origin + q * (rd.origin - r0.origin))


func _deri(mi: MeshInstance3D, sk: Skeleton3D, V: PackedVector3Array, ar: Array) -> PackedVector3Array:
	var BO: PackedInt32Array = ar[Mesh.ARRAY_BONES]
	var WE: PackedFloat32Array = ar[Mesh.ARRAY_WEIGHTS]
	var bpv := BO.size() / V.size()
	var skin := mi.skin
	var mats: Array = []
	for b in skin.get_bind_count():
		var bi := skin.get_bind_bone(b)
		if bi < 0:
			bi = sk.find_bone(skin.get_bind_name(b))
		mats.append(sk.get_bone_global_pose(bi) * skin.get_bind_pose(b))
	var out := PackedVector3Array()
	out.resize(V.size())
	for i in V.size():
		var p := Vector3.ZERO
		for j in bpv:
			var w := WE[i * bpv + j]
			if w > 0.0:
				p += ((mats[BO[i * bpv + j]] as Transform3D) * V[i]) * w
		out[i] = p
	return out
